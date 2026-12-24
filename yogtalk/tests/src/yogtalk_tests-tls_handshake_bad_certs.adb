pragma Alire_Test;

with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;
with Ada.Exceptions;
with Yogtalk.Sockets; use Yogtalk.Sockets;

--  The negative half of the TLS handshake test: every endpoint below serves
--  a certificate that MUST be rejected, so BeginTLSHandshake must raise
--  TLS_Fail (no data is read or written beyond the handshake).
--
--  Every endpoint's outcome and wolfSSL's error string are printed, so one
--  run shows the whole picture; unexpected successes are also collected and
--  raised together at the end.

procedure Yogtalk_Tests.Tls_Handshake_Bad_Certs is

   --  Keep in sync with yogtalk_tests-tls_handshake.adb.
   Ca_Bundle : constant String :=
     "/etc/pki/ca-trust/extracted/pem/tls-ca-bundle.pem";
   Port : constant := 443;

   --  badssl.com endpoints whose certificates MUST be rejected.
   type Bad_Endpoint is (Expired,           --  certificate past its notAfter
                         Wrong_Host,        --  certificate issued for *.google.com
                         Self_Signed,       --  not issued by any CA in the bundle
                         Untrusted_Root,    --  chain roots at an unknown CA
                         Revoked,           --  certificate revoked by its CA
                         Dh480,             --  tiny DHE parameters
                         Rc4);              --  RC4 cipher only

   function Subdomain (E : Bad_Endpoint) return String is
     (case E is
        when Expired        => "expired",
        when Wrong_Host     => "wrong.host",
        when Self_Signed    => "self-signed",
        when Untrusted_Root => "untrusted-root",
        when Revoked        => "revoked",
        when Dh480          => "dh480",
        when Rc4            => "rc4");

   --  Subdomains whose handshake unexpectedly completed.
   Unexpected : Unbounded_String;

begin
   for E in Bad_Endpoint loop
      declare
         --  The Revoked case uses revoked-rsa-dv.ssl.com instead of
         --  badssl.com/revoked, since OCSP querying is weird and not
         --  universal.
         Host : constant String :=
           (if E = Revoked then "revoked-rsa-dv.ssl.com"
            else Subdomain (E) & ".badssl.com");

         Conn : Connection := Connect_To_Server (Host, Port);
         Rejected : Boolean := False;
      begin
         if not Is_Connected (Handle (Conn)) then
            raise Program_Error with "Failed to connect to " & Host & "!";
         end if;

         begin
            BeginTLSHandshake (Conn, Ca_Bundle, Host);
         exception
            when X : TLS_Fail =>
               --  Anything other than success is a pass here: the handshake
               --  was rejected. BeginTLSHandshake packs the failure literal
               --  and wolfSSL's error string into the exception message.
               Rejected := True;
               Ada.Text_IO.Put_Line
                 (Host & ": rejected (" & Ada.Exceptions.Exception_Message (X) & ")");
         end;

         if not Rejected then
            Unexpected :=
              Unexpected &
              (if Length (Unexpected) = 0 then "" else ", ") & Host;
            Ada.Text_IO.Put_Line
              (Host & ": ACCEPTED -- should have been rejected");
         end if;
      end;
   end loop;

   if Length (Unexpected) > 0 then
      raise Program_Error with
        "handshake(s) that should have been rejected, but succeeded: " &
        To_String (Unexpected);
   end if;
end Yogtalk_Tests.Tls_Handshake_Bad_Certs;