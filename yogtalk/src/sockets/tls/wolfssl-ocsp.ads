--  wolfssl-ocsp.ads
--  Thin binding for wolfSSL's context-level OCSP switch, which the main
--  WolfSSL binding does not expose. With OCSP enabled the handshake checks
--  the OCSP responses a peer staples, so a revoked certificate can be
--  rejected -- but only when the server actually staples one.
--  WolfSSL.Ocsp is a child of WolfSSL, so the types it uses (Context_Type,
--  Subprogram_Result, Success, Failure, Is_Valid) are visible through
--  parenthood.
package WolfSSL.Ocsp with SPARK_Mode => On is
   --  Option flags for Enable_OCSP, mirroring wolfSSL's WOLFSSL_OCSP_*
   --  constants. Modular type, so flags combine with the predefined "or"
   --  (e.g. URL_Override or Check_All); the type bounds them to the four
   --  bits wolfSSL defines, and converts straight to the C int it wants.
   type Option_Flags is mod 2 ** 4;

   No_Options            : constant Option_Flags := 0;
   URL_Override          : constant Option_Flags := 2 ** 0;
   --  Use the responder URL set via SetOCSP_OverrideURL, not the one in
   --  the certificate. (WOLFSSL_OCSP_URL_OVERRIDE)
   No_Nonce              : constant Option_Flags := 2 ** 1;
   --  Do not require the OCSP response nonce to match the request. (2)
   Check_All             : constant Option_Flags := 2 ** 2;
   --  Verify every certificate in the chain, not just the leaf. (4)
   Fail_If_Not_Supported : constant Option_Flags := 2 ** 3;
   --  Fail the handshake when a certificate carries no OCSP responder
   --  information. (8)

   function Enable_OCSP
     (Context : Context_Type; Options : Option_Flags := No_Options)
     return Subprogram_Result with Pre => Is_Valid (Context);

   --  Option bits for Use_OCSP_Stapling, mirroring wolfSSL's CSR extension
   --  flags (WOLFSSL_CSR_OCSP_*). Modular, so they combine with "or".
   type Stapling_Options is mod 2;

   No_Stapling_Options : constant Stapling_Options := 0;
   Stapling_Use_Nonce  : constant Stapling_Options := 1;
   --  Include a nonce in the OCSP requests this extension carries
   --  (WOLFSSL_CSR_OCSP_USE_NONCE). The handshake path does not enforce a
   --  matching response nonce (wolfSSL_OCSP_check_nonce is an app-level
   --  API), so this only shapes requests wolfSSL builds itself.

   --  Ask the server to staple an OCSP response: adds wolfSSL's
   --  status_request extension to the ClientHello (C:
   --  wolfSSL_CTX_UseOCSPStapling, status type fixed to WOLFSSL_CSR_OCSP).
   --  Enable_OCSP alone only turns the checking machinery on; servers staple
   --  on demand, so without this request there is no staple to check.
   --  Call before Create_WolfSSL.
   function Use_OCSP_Stapling
     (Context : Context_Type; Options : Stapling_Options := No_Stapling_Options)
     return Subprogram_Result with Pre => Is_Valid (Context);
end WolfSSL.Ocsp;
