--  wolfssl-ocsp.adb
with Interfaces.C;
package body WolfSSL.Ocsp with SPARK_Mode => On is

   function C_Enable_OCSP
     (Context : Context_Type;
      Options : Interfaces.C.int) return Interfaces.C.int
     with Import, Convention => C, External_Name => "wolfSSL_CTX_EnableOCSP";

   function Enable_OCSP
     (Context : Context_Type; Options : Option_Flags := No_Options)
     return Subprogram_Result
   is
      --  wolfSSL_CTX_EnableOCSP returns WOLFSSL_SUCCESS on success and a
      --  negative code otherwise -- the same convention Connect and Attach
      --  use, so the public Success/Failure apply.
      R : constant Interfaces.C.int :=
        C_Enable_OCSP (Context, Interfaces.C.int (Options));
   begin
      if R = Interfaces.C.int (Success) then
         return Success;
      else
         return Failure;
      end if;
   end Enable_OCSP;

   function C_Use_OCSP_Stapling
     (Context     : Context_Type;
      Status_Type : Interfaces.C.unsigned_char;
      Options     : Interfaces.C.unsigned_char) return Interfaces.C.int
     with Import, Convention => C,
          External_Name => "wolfSSL_CTX_UseOCSPStapling";

   function Use_OCSP_Stapling
     (Context : Context_Type; Options : Stapling_Options := No_Stapling_Options)
     return Subprogram_Result
   is
      --  WOLFSSL_CSR_OCSP is the only status type the v1 extension defines
      --  (ssl.h: enum { WOLFSSL_CSR_OCSP = 1 }).
      Csr_OCSP : constant Interfaces.C.unsigned_char := 1;
      R : constant Interfaces.C.int :=
        C_Use_OCSP_Stapling (Context, Csr_OCSP,
                             Interfaces.C.unsigned_char (Options));
   begin
      if R = Interfaces.C.int (Success) then
         return Success;
      else
         return Failure;
      end if;
   end Use_OCSP_Stapling;

end WolfSSL.Ocsp;
