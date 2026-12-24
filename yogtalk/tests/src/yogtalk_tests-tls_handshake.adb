pragma Alire_Test;

with Yogtalk.Sockets; use Yogtalk.Sockets;

procedure Yogtalk_Tests.Tls_Handshake is

   --  xmpps.conversations.im accepts DIRECT TLS on 443.
   --  thanks for being test subjects

   Host : constant String := "xmpps.conversations.im";
   Port : constant := 443;

   Ca_Path : constant String := "/etc/pki/ca-trust/extracted/pem/tls-ca-bundle.pem";

   --  Not constant: BeginTLSHandshake upgrades the connection in place
   --  (registers the read/write callbacks), so it needs a variable.
   Conn : Yogtalk.Sockets.Connection :=
     Yogtalk.Sockets.Connect_To_Server (Host, Port);

begin
   if not Yogtalk.Sockets.Is_Connected (Yogtalk.Sockets.Handle (Conn)) then
      raise Program_Error with
        "Failed to connect! Is " & Host & " reachable on port " &
        Integer'Image (Port) & "?";
   end if;

   --  The new startup: BeginTLSHandshake runs the whole handshake and
   --  registers the r/w callbacks on the connection. It raises TLS_Fail
   --  with the failure literal and wolfSSL's error string if anything
   --  went wrong, so simply reaching the end of the test is the pass.
   Yogtalk.Sockets.BeginTLSHandshake (Conn, Ca_Path, Host);
end Yogtalk_Tests.Tls_Handshake;