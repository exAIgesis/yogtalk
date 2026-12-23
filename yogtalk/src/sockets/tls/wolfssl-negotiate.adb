--  wolfssl-negotiate.adb
package body WolfSSL.Negotiate with SPARK_Mode => On is

   function C_Server return Method_Type with
     Import, Convention => C, External_Name => "wolfTLS_server_method";

   function C_Client return Method_Type with
     Import, Convention => C, External_Name => "wolfTLS_client_method";

   function TLS_Server_Method return Method_Type is
   begin
      return C_Server;
   end TLS_Server_Method;

   function TLS_Client_Method return Method_Type is
   begin
      return C_Client;
   end TLS_Client_Method;

end WolfSSL.Negotiate;