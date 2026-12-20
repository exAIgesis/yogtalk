package body Yogtalk.Sockets
is
	overriding procedure Initialize (Conn : in out Connection) is
	begin
		Conn.Channel := null;
		Conn.Client := No_Socket;
	end Initialize;

	overriding procedure Finalize (Conn : in out Connection) is
	begin
		Disconnect(Conn);
	exception
		-- ignore disconnect fails, just leak the socket.
		when others => null;
	end Finalize;

	function Connect_To_Server (Hostname : String; Port : Port_Type := 5222) return Connection
	is
	begin
		return Conn : Connection do
		declare
			Address : Sock_Addr_Type;
		begin
			-- Resolve Hostname to Inet_Addr
			Address := Network_Socket_Address
			(Addr => Addresses (Get_Host_By_Name(Hostname), 1),
			Port => Port);

			Create_Socket(Conn.Client, Family => Address.Family);
			Connect_Socket(Conn.Client, Address);
			Conn.Channel := Stream (Conn.Client);

			--  NOTE: You will need to read input as raw bytes.
		exception
			when others =>
				Disconnect (Conn);
			end;
		end return;
	end Connect_To_Server;

	procedure Disconnect ( Conn : in out Connection) is
	begin
		if Conn.Channel /= null then
			Free (Conn.Channel);
		end if;
		if Conn.Client /= No_Socket then
			begin
				Close_Socket(Conn.Client);
			exception
				when Socket_Error =>
					null;
			end;
			Conn.Client := No_Socket;
		end if;
	end Disconnect;

	procedure Send (Conn : Connection; Data : in Stream_Element_Array) is
	begin
		Stream_Element_Array'Write(Conn.Channel, Data);
	end Send;


	procedure Receive (Conn : Connection; Data : out Stream_Element_Array) is
	begin
		Stream_Element_Array'Read(Conn.Channel, Data);
	end Receive;

	procedure Receive_To_Text (Conn : Connection; Data : out Stream_Element_Array) is
	begin
		Receive (Conn, Data);
		-- Modify data somehow, perhaps after TLS neg
	end Receive_To_Text;

	procedure Receive_Partial
	  (Conn : Connection;
	   Data : out Stream_Element_Array;
	   Last : out Stream_Element_Offset)
	is
	begin
		--  Straight to recv (2), rather than through the stream: the stream's
		--  Read loops until its buffer is full, which is exactly what a
		--  streaming reader must not do. Last comes back as Data'First - 1 when
		--  the peer has closed, and that is not an error.
		Receive_Socket (Conn.Client, Data, Last);
	end Receive_Partial;

	function Handle (Conn : Connection'Class) return Stream_Handle is
		(Client => Conn.Client);

	function Is_Connected (H : Stream_Handle) return Boolean is
		(H.Client /= No_Socket);

	procedure Receive_Partial
	  (H : Stream_Handle;
	   Data : out Stream_Element_Array;
	   Last : out Stream_Element_Offset)
	is
	begin
		--  Same as the Connection version, through the snapshotted descriptor.
		Receive_Socket (H.Client, Data, Last);
	end Receive_Partial;

end Yogtalk.Sockets;
