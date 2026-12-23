pragma Alire_Test;

with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;
with WolfSSL;
with Yogtalk.Sockets; use Yogtalk.Sockets;
with Yogtalk.Sockets.Tls; use Yogtalk.Sockets.Tls;

--  The negative half of the TLS handshake test: every endpoint below serves
--  a certificate that MUST be rejected, so TLS_Handshake must come back with
--  a failure literal (no data is read or written beyond the handshake).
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
         Host : constant String := Subdomain (E) & ".badssl.com";
         Conn : constant Connection := Connect_To_Server (Host, Port);
         Err : TLS_Failures;
         Details : WolfSSL.Error_Message;
      begin
         if not Is_Connected (Handle (Conn)) then
            raise Program_Error with "Failed to connect to " & Host & "!";
         end if;

        -- Special case: use
        -- Host : constant String := "revoked-rsa-dv.ssl.com";
        -- for revocation test, since OCSP querying is weird and not universal.
        if E /= Revoked then
            TLS_Handshake (Conn, Err, Ca_Bundle, Host, Details);
        else
            TLS_Handshake (Connect_To_Server("revoked-rsa-dv.ssl.com", 443), Err, Ca_Bundle, "revoked-rsa-dv.ssl.com", Details);
        end if;

         --  Anything /= Success is a pass here: the handshake was rejected.
         if Err = Success then
            Unexpected :=
              Unexpected &
              (if Length (Unexpected) = 0 then "" else ", ") & Host;
            Ada.Text_IO.Put_Line
              (Host & ": ACCEPTED -- should have been rejected");
         else
            Ada.Text_IO.Put_Line
              (Host & ": rejected (" & TLS_Failures'Image (Err) &
               (if Details.Last > 0 then ", " & Details.Text else "") & ")");
         end if;
      end;
   end loop;

   if Length (Unexpected) > 0 then
      raise Program_Error with
        "handshake(s) that should have been rejected, but succeeded: " &
        To_String (Unexpected);
   end if;
end Yogtalk_Tests.Tls_Handshake_Bad_Certs;
