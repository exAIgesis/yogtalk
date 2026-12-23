pragma Alire_Test;

with WolfSSL;
with Yogtalk.Sockets; use Yogtalk.Sockets;
with Yogtalk.Sockets.Tls; use Yogtalk.Sockets.Tls;

procedure Yogtalk_Tests.Tls_Handshake is

   --  xmpps.conversations.im accepts DIRECT TLS on 443.
   --  thanks for being test subjects

   Host : constant String := "xmpps.conversations.im";
   Port : constant := 443;

   Ca_Path : constant String := "/etc/pki/ca-trust/extracted/pem/tls-ca-bundle.pem";

   Conn : constant Yogtalk.Sockets.Connection :=
     Yogtalk.Sockets.Connect_To_Server (Host, Port);

   Err : Yogtalk.Sockets.Tls.TLS_Failures;
   Details : WolfSSL.Error_Message;

begin
   if not Yogtalk.Sockets.Is_Connected (Yogtalk.Sockets.Handle(Conn)) then
      raise Program_Error with
        "Failed to connect! Is " & Host & " reachable on port " &
        Integer'Image (Port) & "?";
   end if;

   Yogtalk.Sockets.Tls.TLS_Handshake (Conn, Err, Ca_Path, Host, Details);

   if Err /= Yogtalk.Sockets.Tls.Success then
      raise Program_Error with
        "TLS handshake failed: " &
        Yogtalk.Sockets.Tls.TLS_Failures'Image (Err) &
        (if Details.Last > 0 then " (" & Details.Text & ")" else "");
   end if;
end Yogtalk_Tests.Tls_Handshake;
