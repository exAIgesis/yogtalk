--  Thin bindings for SNI and Host verification. Use as a stopgap until upstream fixes this.
--  WolfSSL.Names is a child of WolfSSL, so the types and constants it uses
--  (WolfSSL_Type, Subprogram_Result, Success, Failure, Is_Valid) are visible.
package WolfSSL.Names with SPARK_Mode => On is
   --  Call both after Create_WolfSSL and before Connect.
   function Use_SNI (Ssl : WolfSSL_Type; Host : String)
     return Subprogram_Result with Pre => Is_Valid (Ssl);
   function Check_Domain_Name (Ssl : WolfSSL_Type; Host : String)
     return Subprogram_Result with Pre => Is_Valid (Ssl);
end WolfSSL.Names;
