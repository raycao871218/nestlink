package com.naslink.android;

import java.net.*;
import java.security.MessageDigest;
import java.util.*;

/**
 * Planet download link from a QR code. Parsing never opens the URL. Accepted forms:
 * {@code harborlink://planet?url=<encoded http(s) URL>[&sha256=<64 hex>]} or a bare https URL.
 * HTTPS may omit the SHA-256 pin; plain HTTP is accepted only with it, so an unencrypted
 * download can never yield a file other than the pinned one. Must match iOS.
 */
public final class PlanetLink {
    public final String url, sha256;
    private PlanetLink(String url,String sha256) { this.url=url; this.sha256=sha256; }
    private static IllegalArgumentException invalid() { return new IllegalArgumentException("planet_link_invalid"); }
    public static PlanetLink parse(String raw) {
        if(raw==null || raw.length()>4096) throw invalid();
        String value=raw.trim();
        try {
            URI uri=new URI(value);
            if("https".equalsIgnoreCase(uri.getScheme())) return new PlanetLink(web(value,false),null);
            if(!"harborlink".equalsIgnoreCase(uri.getScheme()) || !"planet".equalsIgnoreCase(uri.getHost())
                || !(uri.getPath().isEmpty() || uri.getPath().equals("/")) || uri.getRawQuery()==null || uri.getFragment()!=null) throw invalid();
            Map<String,String> fields=new HashMap<>();
            for(String part:uri.getRawQuery().split("&",-1)) {
                String[] pair=part.split("=",2); if(pair.length!=2) throw invalid();
                String key=URLDecoder.decode(pair[0],"UTF-8"), text=URLDecoder.decode(pair[1],"UTF-8");
                if(!Arrays.asList("url","sha256").contains(key) || fields.put(key,text)!=null) throw invalid();
            }
            String hash=fields.get("sha256");
            if(hash!=null && !hash.matches("[0-9a-fA-F]{64}")) throw invalid();
            return new PlanetLink(web(fields.get("url"),hash!=null),hash==null?null:hash.toLowerCase(Locale.ROOT));
        } catch(IllegalArgumentException e) { throw e; }
        catch(Exception e) { throw invalid(); }
    }
    private static String web(String text,boolean pinned) throws URISyntaxException {
        if(text==null || text.length()>2048) throw invalid();
        URI uri=new URI(text);
        String scheme=uri.getScheme();
        if(!("https".equalsIgnoreCase(scheme) || pinned && "http".equalsIgnoreCase(scheme)) || uri.getHost()==null || uri.getHost().isEmpty() || uri.getRawUserInfo()!=null) throw invalid();
        return uri.toASCIIString();
    }
    public boolean insecure() { return url.regionMatches(true,0,"http:",0,5); }
    public String host() { try { return new URI(url).getHost(); } catch(URISyntaxException e) { return ""; } }
    /** Validates the structure and, when pinned, the exact SHA-256. */
    public void verify(byte[] bytes) throws java.io.IOException {
        PlanetSettings.validate(bytes);
        if(sha256!=null && !sha256.equals(hash(bytes))) throw new java.io.IOException("planet_hash_mismatch");
    }
    /**
     * 15 s timeouts, at most 16 KiB. HttpURLConnection never follows a redirect to another
     * protocol; an unpinned link must also end on HTTPS. verify() enforces the pin.
     */
    public byte[] download() throws java.io.IOException {
        URLConnection opened=new URL(url).openConnection();
        if(!(opened instanceof HttpURLConnection) || !(opened instanceof javax.net.ssl.HttpsURLConnection) && sha256==null) throw new java.io.IOException("planet_download_failed");
        HttpURLConnection connection=(HttpURLConnection)opened;
        try {
            connection.setConnectTimeout(15000); connection.setReadTimeout(15000); connection.setUseCaches(false);
            connection.setInstanceFollowRedirects(true);
            if(connection.getResponseCode()!=200 || sha256==null && !"https".equalsIgnoreCase(connection.getURL().getProtocol())) throw new java.io.IOException("planet_download_failed");
            long length=connection.getContentLengthLong();
            if(length>PlanetSettings.MAX_SIZE) throw new java.io.IOException("planet_invalid");
            byte[] bytes;
            try(java.io.InputStream input=connection.getInputStream()) { bytes=PlanetSettings.read(input); }
            verify(bytes); return bytes;
        } finally { connection.disconnect(); }
    }
    public static String hash(byte[] bytes) {
        try {
            StringBuilder text=new StringBuilder();
            for(byte b:MessageDigest.getInstance("SHA-256").digest(bytes)) text.append(String.format(Locale.ROOT,"%02x",b));
            return text.toString();
        } catch(Exception e) { throw new IllegalStateException(e); }
    }
    public static String encode(String url,byte[] planet) {
        try {
            String value="harborlink://planet?url="+URLEncoder.encode(url,"UTF-8")+(planet==null?"":"&sha256="+hash(planet));
            parse(value); return value;
        } catch(java.io.UnsupportedEncodingException e) { throw new AssertionError(e); }
    }
}
