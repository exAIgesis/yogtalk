--  wolfssl-negotiate.ads
--  The generic TLS methods (for negotiating TLS version), which the main WolfSSL binding does not expose.
package WolfSSL.Negotiate with SPARK_Mode => On is
   function TLS_Server_Method return Method_Type;
   function TLS_Client_Method return Method_Type;
end WolfSSL.Negotiate;
