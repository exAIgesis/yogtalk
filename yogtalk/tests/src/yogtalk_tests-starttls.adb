pragma Alire_Test;

with Ada.Streams;     use Ada.Streams;
with WolfSSL;
with Yogtalk.Sockets; use Yogtalk.Sockets;

--  The end-to-end STARTTLS transition (RFC 6120 3.7 / XEP-0117 flow):
--  open a plaintext XMPP stream, ask for TLS, complete the wolfSSL
--  handshake through BeginTLSHandshake, then re-open the stream over the
--  encrypted channel and check the server's reply comes back through the
--  TLS path of Send / Receive_Partial.
--
--  conversations.im offers STARTTLS on 5222. Keep the CA bundle path in
--  sync with yogtalk_tests-tls_handshake.adb.

procedure Yogtalk_Tests.Starttls is

   Host : constant String := "conversations.im";
   Port : constant := 5222;

   Ca_Path : constant String :=
     "/etc/pki/ca-trust/extracted/pem/tls-ca-bundle.pem";

   --  Not constant: BeginTLSHandshake upgrades the connection in place.
   Conn : Connection := Connect_To_Server (Host, Port);

   function To_Bytes (S : String) return WolfSSL.Byte_Array is
      Result : WolfSSL.Byte_Array (1 .. S'Length);
   begin
      for J in S'Range loop
         --  Byte_Array is indexed by size_t, so the Integer loop
         --  variable must be converted at the indexing site.
         Result (WolfSSL.Byte_Index (J)) :=
           WolfSSL.Byte_Type'Val (Character'Pos (S (J)));
      end loop;

      return Result;
   end To_Bytes;

   --  The plaintext stream opening, and the STARTTLS request stanza.
   Stream_Open : constant WolfSSL.Byte_Array := To_Bytes
     ("<?xml version='1.0'?>" &
      "<stream:stream to='" & Host & "'" &
      " xmlns='jabber:client'" &
      " xmlns:stream='http://etherx.jabber.org/streams'" &
      " version='1.0'>");

   Starttls_Stanza : constant WolfSSL.Byte_Array := To_Bytes
     ("<starttls xmlns='urn:ietf:params:xml:ns:xmpp-tls'/>");

   --  The server's stream openings are far below this; a record larger
   --  than the buffer would raise TLS_Receive_Fail rather than truncate.
   Buffer : Stream_Element_Array (1 .. 4096);
   Last   : Stream_Element_Offset;

   --  True when Pattern occurs in the bytes read so far (Buffer
   --  (Buffer'First .. Last)).
   function Contains (Pattern : String) return Boolean is
      Match : Boolean := False;
   begin
      if Pattern'Length <= Natural (Last - Buffer'First + 1) then
         for I in Buffer'First
                  .. Last - Stream_Element_Offset (Pattern'Length) + 1
         loop
            Match := True;
            for J in Pattern'Range loop
               if Buffer (I + Stream_Element_Offset (J - Pattern'First))
                  /= Stream_Element'Val (Character'Pos (Pattern (J)))
               then
                  Match := False;
                  exit;
               end if;
            end loop;
            if Match then
               exit;
            end if;
         end loop;
      end if;

      return Match;
   end Contains;

   --  Read until Pattern shows up in what arrives. A stanza split across
   --  TCP segments is not re-assembled here -- the server sends these
   --  openings as single small writes -- so one contiguous read finding
   --  the pattern is the success condition. Peer close is a failure:
   --  the server went away before it said what it had to say.
   procedure Read_Until (Pattern : String; What : String) is
   begin
      loop
         Receive_Partial (Conn, Buffer, Last);

         if Last >= Buffer'First then
            if Contains (Pattern) then
               return;
            end if;
            --  Some other bytes arrived (e.g. the stream opening that
            --  precedes <proceed/>); keep reading.
         else
            raise Program_Error with
              "connection closed while waiting for " & What;
         end if;
      end loop;

   end Read_Until;

begin
   if not Is_Connected (Handle (Conn)) then
      raise Program_Error with
        "Failed to connect! Is " & Host & " reachable on port " &
        Integer'Image (Port) & "?";
   end if;

   --  Plaintext phase: open the stream, then ask for TLS. Both go through
   --  the plaintext branch of Send (no callbacks registered yet).
   Conn.Send (Stream_Open);
   Conn.Send (Starttls_Stanza);

   --  The server must answer with <proceed/> before the handshake.
   Read_Until ("proceed", "the server's <proceed/>");

   --  Switch to TLS on the same socket. Raises TLS_Fail (failing the
   --  test) if the handshake or certificate verification breaks.
   BeginTLSHandshake (Conn, Ca_Path, Host);

   --  Encrypted phase: RFC 6120 3.7 requires a fresh stream after the
   --  negotiation. This Send goes through the TLS branch (writeCB is
   --  registered now), and the server's opening comes back decrypted
   --  through the TLS branch of Receive_Partial.
   Conn.Send (Stream_Open);
   Read_Until ("<stream", "the server's post-TLS stream opening");

end Yogtalk_Tests.Starttls;
