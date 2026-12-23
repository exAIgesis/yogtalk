with WolfSSL;

package Yogtalk.Sockets.Tls with SPARK_Mode => On is

    -- Globals for WolfSSL
    Ctx : WolfSSL.Context_Type;
    Ssl : WolfSSL.WolfSSL_Type;

    type TLS_Failures is (
        Success,
        Initialize_Fail,
        CTX_Create_Fail,
        OCSP_Enable_Fail,
        OCSP_Stapling_Fail,
        CA_Load_Fail,
        SSL_Obj_Create_Fail,
        SNI_Set_Fail,
        Domain_Check_Fail,
        Attach_Fail,
        Handshake_Fail,
        Finalize_Fail
    );

    -- Return a modified Handle of a Connection type that rewrites TLS-encrypted bytes on the fly.
    -- On failure, return handle unmodified.
    -- Caller is in charge of situating this Handshake properly (DIRECT TLS VS START TLS)
    -- error is Success when the handshake completes; a failure literal says
    -- where it broke. Hostname is sent as SNI and used to verify the server.
    -- details carries wolfSSL's human-readable error string for the stages
    -- that have an SSL object to ask (SNI, domain check, attach, handshake)
    -- it stays empty for the earlier ones, where the literal says enough.
    procedure TLS_Handshake
    ( conn : in Connection;
    error : out TLS_Failures;
    caPath : in String;
    Hostname : in String;
    details : out WolfSSL.Error_Message
    )
    with
    Pre => Is_Connected(Handle(conn)),
    Post => not WolfSSL.Is_Valid(Ssl) and then not WolfSSL.Is_Valid(Ctx)
    ;

end Yogtalk.Sockets.Tls;
