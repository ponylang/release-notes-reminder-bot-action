use "collections"
use "files"
use "net"
use req = "github_rest_api/request"

primitive _TrustStore
  fun apply(auth: FileAuth, vars: Map[String, String] val): SSLContext val ? =>
    let file = _configured(auth, vars, "SSL_CERT_FILE")?
    let dir = _configured(auth, vars, "SSL_CERT_DIR")?
    match dir
    | let path: FilePath =>
      if path.path.contains(":") or not FileInfo(path)?.directory then error end
    end
    if (file isnt None) or (dir isnt None) then
      return recover val
        SSLContext .> set_client_verify(true) .> set_authority(file, dir)?
      end
    end

    let paths =
      [ "/etc/ssl/certs/ca-certificates.crt"
        "/etc/ssl/cert.pem"
        "/etc/pki/tls/certs/ca-bundle.crt" ]
    for path in paths.values() do
      try
        return recover val
          SSLContext
            .> set_client_verify(true)
            .> set_authority(FilePath(auth, path))?
        end
      end
    end
    req.SSLContextFactory()

  fun _configured(auth: FileAuth, vars: Map[String, String] val, name: String)
    : (FilePath | None) ?
  =>
    let value = try vars(name)? else return None end
    if value.size() == 0 then error end
    FilePath(auth, value)
