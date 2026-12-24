with WolfSSL; use WolfSSL; pragma Elaborate_All (WolfSSL);
with WolfSSL.Names;
with WolfSSL.Negotiate;
with WolfSSL.Ocsp;

package body Yogtalk.Sockets.Tls with SPARK_Mode => On is

    procedure TLS_Handshake (
    conn : in out Connection;
    error : out TLS_Failures;
    caPath : in String;
    Hostname : in String;
    details : out WolfSSL.Error_Message;
    Ctx : in out WolfSSL.Context_Type;
    Ssl : in out WolfSSL.WolfSSL_Type
    )
    is
        Result : WolfSSL.Subprogram_Result;
        hndl : constant Yogtalk.Sockets.Stream_Handle := Yogtalk.Sockets.Handle(conn);

        --  Best effort: fill details from the failed wolfSSL call. Valid only
        --  once Ssl exists; call before freeing it.
        procedure Capture_Error is
            Code : WolfSSL.Error_Code;
        begin
            Code := WolfSSL.Get_Error (Ssl, Result);
            WolfSSL.Error (Code, details);
        end Capture_Error;

        -- Fill tls_rec, which is only valid if there is no error.
    begin
        details := (Last => 0, Text => "");

        Result := WolfSSL.Initialize;
        if Result /= WolfSSL.Success then
            error := Initialize_Fail;
            return;
        end if;


        -- Negotiate the highest TLS version both sides support (downgrade
        -- allowed); pin a version-specific method if you need one.
        -- note: client certs not supported. we can only verify the server.
        -- remember to use a CA from somewhere legit. steal from /ca-certificates!
        -- set up crypto
        CryptoSetup : declare
            Method : WolfSSL.Method_Type :=
              WolfSSL.Negotiate.TLS_Client_Method;
        begin
            -- create wolfssl ctx
            WolfSSL.Create_Context (Method => Method, Context => Ctx);
            if not WolfSSL.Is_Valid (Ctx) then
                WolfSSL.Free (Context => Ctx);
                error := CTX_Create_Fail;
                return;
            end if;

            -- Enable OCSP checking so a stapled response can reject a
            -- revoked certificate (no-op unless the peer staples one).
            Result := WolfSSL.Ocsp.Enable_OCSP (Context => Ctx);
            if Result /= WolfSSL.Success then
                WolfSSL.Free (Context => Ctx);
                error := OCSP_Enable_Fail;
                return;
            end if;
            -- Ask the server to staple an OCSP response: adds the
            -- status_request extension to the ClientHello. Enable_OCSP only
            -- turns the checking machinery on, and servers staple on demand
            -- -- without this request there is no staple to check, and
            -- wolfSSL's fallback live lookup is advisory, not enforced.
            Result := WolfSSL.Ocsp.Use_OCSP_Stapling (Context => Ctx);
            if Result /= WolfSSL.Success then
                WolfSSL.Free (Context => Ctx);
                error := OCSP_Stapling_Fail;
                return;
            end if;

            -- set mode
            WolfSSL.Set_Verify (Context => Ctx, Mode => WolfSSL.Verify_Peer);
            -- load CA certs from caPath
            Result := WolfSSL.Load_Verify_Locations (Context => Ctx, File => caPath, Path => "");
            if Result /= WolfSSL.Success then
                WolfSSL.Free (Context => Ctx);
                error := CA_Load_Fail;
                return;
            end if;
            -- Create WolfSSL object
            WolfSSL.Create_WolfSSL (Context => Ctx, Ssl => Ssl);
            if not WolfSSL.Is_Valid (Ssl) then
                WolfSSL.Free (Ssl);
                WolfSSL.Free (Context => Ctx);
                error := SSL_Obj_Create_Fail;
                return;
            end if;
            -- SNI + hostname check. Without SNI the server cannot pick the
            -- right certificate; without the domain check we would accept a
            -- valid certificate for any other host.
            Result := WolfSSL.Names.Use_SNI (Ssl, Hostname);
            if Result /= WolfSSL.Success then
                Capture_Error;
                WolfSSL.Free (Ssl);
                WolfSSL.Free (Context => Ctx);
                error := SNI_Set_Fail;
                return;
            end if;

            Result := WolfSSL.Names.Check_Domain_Name (Ssl, Hostname);
            if Result /= WolfSSL.Success then
                Capture_Error;
                WolfSSL.Free (Ssl);
                WolfSSL.Free (Context => Ctx);
                error := Domain_Check_Fail;
                return;
            end if;
        end CryptoSetup;

        NegotiateCrypto :
        begin
            -- Attach WolfSSL to socket
            -- Problem: the Socket type is private.
            Result := WolfSSL.Attach (Ssl => Ssl, Socket => To_C(hndl));
            if Result /= WolfSSL.Success then
                Capture_Error;
                WolfSSL.Free (Ssl);
                WolfSSL.Free (Context => Ctx);
                error := Attach_Fail;
                return;
            end if;
            -- Do handshake
            Result := WolfSSL.Connect (Ssl);
            if Result /= WolfSSL.Success then
                Capture_Error;
                WolfSSL.Free (Ssl);
                WolfSSL.Free (Context => Ctx);
                error := Handshake_Fail;
                return;
            end if;
        end NegotiateCrypto;

        --  Handshake complete
        error := Success;

        -- Register Writer to Connection
        conn.RegisterWriteCB(WolfSSL.Write'Access);
        -- Register Reader to Connect
        conn.RegisterReadCB(WolfSSL.Read'Access);

        -- we're done!
        return;
    end TLS_Handshake;

end Yogtalk.Sockets.Tls;

 --       WolfSSL.Free (Ssl);
 --       WolfSSL.Free (Context => Ctx);
 --       Result := WolfSSL.Finalize;
 --       if Result /= WolfSSL.Success then
 --           error := Finalize_Fail;
 --           return;
 --       end if;
