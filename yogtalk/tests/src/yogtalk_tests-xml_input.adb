pragma Alire_Test;

with Unicode;
with WolfSSL;
with Yogtalk.Sockets; use Yogtalk.Sockets;
with Yogtalk.XML.Input;
with Yogtalk.XML.Input.TCP;

procedure Yogtalk_Tests.XML_Input is

   --  A stanza small enough to arrive in one piece, and ASCII only, so that the
   --  byte-at-a-time reader and the wire agree on what a character is.

   Test_Stanza : constant String :=
     "<stream:stream version='1.0' xmlns='urn:ietf:params:xml:ns:xmpp-streams'/>";

   --  Send takes a WolfSSL.Byte_Array (Interfaces.C.char_array) so the same
   --  buffer flows through both the plaintext and the TLS paths.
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

   Stanza : constant WolfSSL.Byte_Array := To_Bytes (Test_Stanza);

   --  The connection stays an ordinary local: the reader stores a copy of a
   --  non-owning handle snapshot (see Yogtalk.Sockets.Stream_Handle), not a
   --  reference to the connection.
   Conn : constant Yogtalk.Sockets.Connection :=
     Yogtalk.Sockets.Connect_To_Server ("localhost");

   Input : Yogtalk.XML.Input.TCP.SEA_Input;

   C : Unicode.Unicode_Char;

begin
   if not Yogtalk.Sockets.Is_Connected (Handle(Conn)) then
      raise Program_Error with
        "Failed to connect! Is the echo server running?";
   end if;

   Yogtalk.XML.Input.TCP.Open (Yogtalk.Sockets.Handle (Conn), Input);

   --  Nothing has been sent yet, so there is nothing to read. That is not end
   --  of input, and the reader must not report it as such.
   if Yogtalk.XML.Input.TCP.Eof (Input) then
      raise Program_Error with "Eof reported before anything was sent";
   end if;

   Conn.Send (Stanza);

   for J in Test_Stanza'Range loop
      Yogtalk.XML.Input.TCP.Next_Char (From => Input, C => C);

      if Unicode.Unicode_Char'Pos (C) /= Character'Pos (Test_Stanza (J)) then
         raise Program_Error with
           "character " & Integer'Image (J) &
           " read back differently from the stanza that was sent";
      end if;
   end loop;

   --  Every byte has been read, but the peer is still connected, so the stream
   --  is not at end of input.
   if Yogtalk.XML.Input.TCP.Eof (Input) then
      raise Program_Error with
        "Eof reported while the connection is still open";
   end if;

   --  Closing the reader must leave the connection alone.
   Yogtalk.XML.Input.TCP.Close (Input);

   if not Yogtalk.Sockets.Is_Connected (Handle(Conn)) then
      raise Program_Error with "Close took down a borrowed connection";
   end if;

end Yogtalk_Tests.XML_Input;
