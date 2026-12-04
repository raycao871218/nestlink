import com.naslink.android.PlanetLink;
import java.nio.file.*;

public final class PlanetLinkTest {
    static void check(boolean ok,String message) { if(!ok) throw new AssertionError(message); }
    static void reject(String value) {
        try { PlanetLink.parse(value); throw new AssertionError("accepted "+value); }
        catch(IllegalArgumentException expected) {}
    }
    public static void main(String[] args) throws Exception {
        byte[] planet=Files.readAllBytes(Paths.get(args[0]));
        String hash=PlanetLink.hash(planet);
        PlanetLink bare=PlanetLink.parse("  https://example.com/zt/planet  ");
        check(bare.url.equals("https://example.com/zt/planet") && bare.sha256==null && bare.host().equals("example.com"),"bare HTTPS URL");
        String code=PlanetLink.encode("https://example.com/zt/planet?v=2&x=%2B+1",planet);
        PlanetLink pinned=PlanetLink.parse(code);
        check(pinned.url.equals("https://example.com/zt/planet?v=2&x=%2B+1"),"encoded URL round-trip: "+pinned.url);
        check(PlanetLink.parse("harborlink://planet?url=https%3A%2F%2Fexample.com%2Fp%3Fx%3D%252B%2B1").url.equals("https://example.com/p?x=%2B+1"),"iOS-encoded link decodes the same");
        check(hash.equals(pinned.sha256),"SHA-256 pinned");
        check(PlanetLink.parse("harborlink://planet?url=https%3A%2F%2Fexample.com%2Fplanet&sha256="+hash.toUpperCase()).sha256.equals(hash),"hash normalized");
        pinned.verify(planet); bare.verify(planet);
        PlanetLink http=PlanetLink.parse(PlanetLink.encode("http://example.com/planet",planet));
        check(http.url.equals("http://example.com/planet") && http.insecure() && hash.equals(http.sha256) && !pinned.insecure(),"pinned HTTP accepted");
        http.verify(planet);
        byte[] changed=planet.clone(); changed[changed.length-1]^=1;
        try { PlanetLink.parse("harborlink://planet?url=https%3A%2F%2Fexample.com%2Fplanet&sha256="+PlanetLink.hash(changed)).verify(planet); throw new AssertionError("hash mismatch accepted"); }
        catch(java.io.IOException e) { check("planet_hash_mismatch".equals(e.getMessage()),"mismatch reason"); }
        try { bare.verify(new byte[10]); throw new AssertionError("invalid Planet accepted"); }
        catch(java.io.IOException e) { check("planet_invalid".equals(e.getMessage()),"format reason"); }
        for(String bad:new String[]{null,"","http://example.com/planet","ftp://example.com/planet","https:///planet","https://user:pw@example.com/planet",
            "harborlink://planet?url=http%3A%2F%2Fexample.com%2Fplanet","harborlink://planet?url=https%3A%2F%2Fexample.com%2Fp&sha256=abc",
            "harborlink://planet?url=https%3A%2F%2Fexample.com%2Fp&url=https%3A%2F%2Fexample.com%2Fq","harborlink://planet?url=https%3A%2F%2Fexample.com%2Fp&token=x",
            "harborlink://planet?sha256="+hash,"harborlink://join?network=0123456789abcdef","harborlink://planet?url=https%3A%2F%2Fexample.com%2Fp#x",
            "0123456789abcdef","https://"+"a".repeat(2050)+".com/planet","x".repeat(4097)}) reject(bad);
        System.out.println("PASS Planet links: HTTPS or SHA-256-pinned HTTP, strict query, encode round-trip, format and hash verification");
    }
}
