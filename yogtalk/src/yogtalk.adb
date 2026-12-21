-- Entry point for shared object call.
with Yogtalk.XML;
with Yogtalk.XML.Input.TCP;
with Yogtalk.Sockets;
with GNAT.Sockets;

package body Yogtalk with SPARK_Mode => On is
	procedure BeginXMPPSession (hostname : in chars_ptr; port : in unsigned) is
	    address : constant String := Value(hostname);
	begin
	    PortCheck :
		begin
            if (port > 65535) then
                return;
            end if;
        end PortCheck;

		-- May fail with an exception, we need to catch it (otherwise it breaks python).
		ConnectCheck:
		declare
		    conn : constant Yogtalk.Sockets.Connection := Yogtalk.Sockets.Connect_To_Server(address, GNAT.Sockets.Port_Type(port));
            Input : Yogtalk.XML.Input.TCP.SEA_Input;
		begin
            -- Make sure we are actually connected.
            if not Yogtalk.Sockets.Is_Connected (Conn) then
                return;
            end if;
			-- Great, now send the initial handshake.


        exception
            when others =>
                return;
        end ConnectCheck;
	end BeginXMPPSession;
end Yogtalk;
