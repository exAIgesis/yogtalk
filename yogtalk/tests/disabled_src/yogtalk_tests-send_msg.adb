pragma Alire_Test;
with Yogtalk.Sockets; use Yogtalk.Sockets;
with Ada.Streams; use Ada.Streams;

procedure Yogtalk_Tests.Send_Msg is
	Conn : constant Connection := Connect_To_Server("localhost");
	test_str : constant String := "Hello World!";

	function To_Bytes (S : String) return Stream_Element_Array is
        Result : Stream_Element_Array (1 .. S'Length);
    begin
        for J in S'Range loop
            Result (Stream_Element_Offset (J - S'First + 1)) :=
               Stream_Element'Val (Character'Pos (S (J)));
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
