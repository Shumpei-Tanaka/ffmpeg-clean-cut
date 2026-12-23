ffmpeg_env() {
    (
        export LD_LIBRARY_PATH="/data/user/0/com.deniscerri.ytdl/no_backup/ytdlnis/packages/python/usr/lib:/data/user/0/com.deniscerri.ytdl/no_backup/ytdlnis/packages/ffmpeg/usr/lib:/data/user/0/com.deniscerri.ytdl/no_backup/ytdlnis/packages/aria2c/usr/lib:/data/app/~~-7SfaBJWrEnf3xoGTLha3Q==/com.deniscerri.ytdl-omPgAikdur3EtD7z8xt2eA==/lib/arm64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
        export PYTHONHOME="/data/user/0/com.deniscerri.ytdl/no_backup/ytdlnis/packages/python/usr"
        export SSL_CERT_FILE="/data/user/0/com.deniscerri.ytdl/no_backup/ytdlnis/packages/python/usr/etc/tls/cert.pem"
        export OPENSSL_CONF=""
        exec "$@"
    )
}

ffprobe() { 
    ffmpeg_env "/data/app/~~-7SfaBJWrEnf3xoGTLha3Q==/com.deniscerri.ytdl-omPgAikdur3EtD7z8xt2eA==/lib/arm64/libffprobe.so" "$@"; 
}
