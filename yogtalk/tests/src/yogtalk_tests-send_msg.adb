pragma Alire_Test;
with Yogtalk.Sockets; use Yogtalk.Sockets;
with WolfSSL;

procedure Yogtalk_Tests.Send_Msg is
	Conn : constant Connection := Connect_To_Server("localhost");
	test_str : constant String := "Hello World!";

	--  Send takes a WolfSSL.Byte_Array (Interfaces.C.char_array) so the same
	--  buffer flows through both the plaintext and the TLS paths.
	function To_Bytes (S : String) return WolfSSL.Byte_Array is
        Result : WolfSSL.Byte_Array (1 .. S'Length);
    begin
        for J in S'Range loop
            --  Byte_Array is indexed by size_t, so the Integer loop
            --  variable must be converted at the indexing site.
            Result (WolfSSL.Byte_Index (J)) :=
              WolfSSL.Byte_Type'Val (Character'Pos (S (J)));
        end loop;

        return Result;
    end To_Bytes;
begin
	if Is_Connected (Handle(Conn)) then
		Conn.Send(To_Bytes(test_str));
	else
		raise Program_Error with "Failed to connect! Is the echo server running?";
	end if;
end Yogtalk_Tests.Send_Msg;
