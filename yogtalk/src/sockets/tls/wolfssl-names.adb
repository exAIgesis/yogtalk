with Interfaces.C;
package body WolfSSL.Names with SPARK_Mode => On is

   function C_Use_SNI
     (Ssl  : WolfSSL_Type;
      Kind : Interfaces.C.unsigned_char;
      Data : Interfaces.C.char_array;
      Size : Interfaces.C.unsigned_short) return Interfaces.C.int
     with Import, Convention => C, External_Name => "wolfSSL_UseSNI";

   function C_Check_Domain_Name
     (Ssl : WolfSSL_Type;
      Dn  : Interfaces.C.char_array) return Interfaces.C.int
     with Import, Convention => C,
          External_Name => "wolfSSL_check_domain_name";

   --  Get_WolfSSL_Success lives in the binding's private part, so compare
   --  against the public Success constant instead.
   function To_Result (R : Interfaces.C.int) return Subprogram_Result is
     (if R = Interfaces.C.int (Success) then Success else Failure);

   function Use_SNI (Ssl : WolfSSL_Type; Host : String)
     return Subprogram_Result is
   begin
      if Host'Length = 0 or else Host'Length > 255 then
         return Failure;
      end if;
      return To_Result (C_Use_SNI
        (Ssl, 0, Interfaces.C.To_C (Host, Append_Nul => False),
         Interfaces.C.unsigned_short (Host'Length)));
   end Use_SNI;

   function Check_Domain_Name (Ssl : WolfSSL_Type; Host : String)
     return Subprogram_Result is
   begin
      return To_Result (C_Check_Domain_Name (Ssl, Interfaces.C.To_C (Host)));
   end Check_Domain_Name;
end WolfSSL.Names;
