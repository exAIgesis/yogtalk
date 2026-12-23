-- Entry point for shared object call.
with Ada.Text_IO;
with Yogtalk.XML;
with Yogtalk.XML.Input.TCP;
with Yogtalk.Sockets;
with GNAT.Sockets;
with Ada.Exceptions;
with Yogtalk.Sockets.Tls;

-- No point in keep SPARK_Mode on here, since it's called from python anyway. Plus SPARK off means I can actually print useful exception messages...
package body Yogtalk with SPARK_Mode => Off is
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
            if not Yogtalk.Sockets.Is_Connected (Yogtalk.Sockets.Handle(Conn)) then
                return;
            end if;
			-- Great, now send the initial handshake.


        exception
            when O : others =>
                Ada.Text_IO.Put_Line(Ada.Text_IO.Standard_Error, Ada.Exceptions.Exception_Message(O));
                return;
        end ConnectCheck;
	end BeginXMPPSession;
end Yogtalk;
