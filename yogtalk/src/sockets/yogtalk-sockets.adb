with Yogtalk.Sockets.Tls; use type Yogtalk.Sockets.Tls.TLS_Failures;
with WolfSSL; use type WolfSSL.Subprogram_Result;
package body Yogtalk.Sockets
is
	overriding procedure Initialize (Conn : in out Connection) is
	begin
		-- Conn.Channel := null;
		Conn.Client := No_Socket;
	end Initialize;

	overriding procedure Finalize (Conn : in out Connection) is
    begin
        -- If TLS was set up, clear it
        if Conn.writeCB /= null and then Conn.readCB /= null then
            -- Best effort: send close_notify before the session and the
            -- socket go away, so the peer can tell a clean end of session
            -- from a dropped connection. The result is deliberately
            -- ignored -- cleanup has nothing useful to do with it.
            declare
               Ignored : WolfSSL.Subprogram_Result := WolfSSL.Shutdown (Conn.Ssl);
               pragma Unreferenced (Ignored);
            begin
               null;
            end;
            WolfSSL.Free(Conn.Ssl);
            WolfSSL.Free(Conn.Ctx);
        end if;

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
			-- Conn.Channel := Stream (Conn.Client);

			--  NOTE: You will need to read input as raw bytes.
		exception
			when others =>
				Disconnect (Conn);
			end;
		end return;
	end Connect_To_Server;

	procedure Disconnect ( Conn : in out Connection) is
	begin
		--if Conn.Channel /= null then
		--	Free (Conn.Channel);
		--end if;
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

	procedure Send (Conn : Connection; data : WolfSSL.Byte_Array) is
        Output : WolfSSL.Write_Result;

		procedure Send_Chars is
			pragma Compile_Time_Error
			  (WolfSSL.Byte_Type'Size /= Stream_Element'Size,
			   "char and Stream_Element differ");

			Bytes : constant Stream_Element_Array (1 .. data'Length)
			  with Import, Address => data'Address;

			First : Stream_Element_Offset := Bytes'First;
			Last  : Stream_Element_Offset;
		begin
			while First <= Bytes'Last loop
				Send_Socket (Conn.Client, Bytes (First .. Bytes'Last), Last);
				if Last < First then
					raise Send_Fail with "connection closed during send";
				end if;
				First := Last + 1;
			end loop;
		end Send_Chars;
	begin
        if Conn.writeCB /= null and then Conn.readCB /= null then
            -- TLS is ready
			Conn.writeCB(Conn.Ssl, data, Output);
            if not Output.Success or else Natural (Output.Bytes_Written) < data'Length then
                raise TLS_Send_Fail;
            end if;
        else
            -- TLS is not ready, don't send private stuff
            Send_Chars;
        end if;
	end Send;

    -- Receive will read until the entire Data array is full. For receiving a full payload.
	--procedure Receive (Conn : Connection; Data : out Stream_Element_Array) is
	--begin
	--	Stream_Element_Array'Read(Conn.Channel, Data);
	--end Receive;

    -- STUB
	--procedure Receive_To_Text (Conn : Connection; Data : out Stream_Element_Array) is
	--begin
	--	Receive (Conn, Data);
	--	-- Modify data somehow, perhaps after TLS neg
	--end Receive_To_Text;

	-- Receive partial wraps recv(), and will return once any data is available.
	-- When peer is closed, 'Last = Data'First - 1.
	-- Use 'Last to see how much was read.
	procedure Receive_Partial
	  (Conn : Connection;
	   Data : out Stream_Element_Array;
	   Last : out Stream_Element_Offset)
	is
		procedure Receive_TLS is
			pragma Compile_Time_Error
			  (WolfSSL.Byte_Type'Size /= Stream_Element'Size,
			   "char and Stream_Element differ");

			Result : WolfSSL.Read_Result;
			Count  : WolfSSL.Byte_Index;
		begin
			Conn.readCB (Conn.Ssl, Result);
			if not Result.Success then
				--  WolfSSL.Read maps a closed session (close_notify alert or
				--  bare peer close) to Success = False with Code = 0 -- the
				--  raw return of wolfSSL_read. That is EOF. < 0 indicates
				--  an actual error.
				if Result.Code = 0 then
					Last := Data'First - 1;
					return;
				end if;
				raise TLS_Receive_Fail with "TLS read failed: "
				       & WolfSSL.Subprogram_Result'Image (Result.Code);
			end if;

			Count := Result.Last;
			if Natural (Count) > Data'Length then
				raise TLS_Receive_Fail with "TLS payload does not fit Data";
			end if;

			--  Result.Buffer is a char_array and Data is a
			--  Stream_Element_Array: view the first Count elements of Data as
			--  a Byte_Array and copy in bulk. The compile-time guard above is
			--  what makes the reinterpretation safe.
			declare
				Target : WolfSSL.Byte_Array (1 .. Count)
				  with Import, Address => Data'Address;
			begin
				Target := Result.Buffer (1 .. Count);
			end;

			Last := Data'First + Stream_Element_Offset (Count) - 1;
		end Receive_TLS;
	begin
		if Conn.writeCB /= null and then Conn.readCB /= null then
			-- TLS is ready
			Receive_TLS;
		else
			-- TLS is not ready, plaintext read
			Receive_Socket (Conn.Client, Data, Last);
		end if;
	end Receive_Partial;

    -- See .ads for information regarding Handles.
	function Handle (Conn : Connection'Class) return Stream_Handle is
		(Client => Conn.Client);

	procedure Receive_Partial
	  (H : Stream_Handle;
	   Data : out Stream_Element_Array;
	   Last : out Stream_Element_Offset)
	is
	begin
		--  Same as the Connection version, through the snapshotted descriptor.
		Receive_Socket (H.Client, Data, Last);
	end Receive_Partial;

    procedure RegisterWriteCB (conn : in out Connection; cb : in WriteTLSCallbackAccess) is
    begin
        conn.writeCB := cb;
    end;

    procedure RegisterReadCB (conn : in out Connection; cb : in ReadTLSCallbackAccess) is
    begin
        conn.readCB := cb;
    end;

    procedure BeginTLSHandshake (conn : in out Connection;
    caPath : in String;
    Hostname : in String
    ) is
        error : Yogtalk.Sockets.Tls.TLS_Failures;
        details : WolfSSL.Error_message;
    begin
        Yogtalk.Sockets.Tls.TLS_Handshake (
        conn, error, caPath, Hostname, details, conn.Ctx, conn.Ssl
        );
        if error /= Yogtalk.Sockets.Tls.Success then
            raise TLS_Fail with error'Image & ": " & details.Text;
        end if;
    end;

end Yogtalk.Sockets;
