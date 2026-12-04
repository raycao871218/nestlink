import com.naslink.android.ConnectionHealth;
import com.naslink.android.EthernetBridge;
import com.naslink.android.HomeNetworkSettings;
import com.naslink.android.RoutingMode;
import java.nio.ByteBuffer;
import java.util.*;

public final class RoutingModeTest {
    static final long CLIENT=0x021122334455L;
    static final int LOCAL=0x0a000011, NAS=0x0a000002, ROUTER=0x0a000005;
    static void check(boolean ok,String message) { if(!ok) throw new AssertionError(message); }
    static byte[] packet(int dest) {
        byte[] p=new byte[20]; p[0]=0x45;p[3]=20;p[8]=64;p[9]=6;
        ByteBuffer.wrap(p).putInt(12,LOCAL).putInt(16,dest);return p;
    }
    public static void main(String[] args) {
        check(RoutingMode.resolve(null,"").equals(RoutingMode.ZEROTIER_ONLY) && RoutingMode.resolve(null,null).equals(RoutingMode.ZEROTIER_ONLY),"new installations default to ZeroTier only");
        check(RoutingMode.resolve(null,"0123456789abcdef").equals(RoutingMode.NAS_GATEWAY) && RoutingMode.resolve("bogus","0123456789abcdef").equals(RoutingMode.NAS_GATEWAY),"configured installations without a stored mode keep the NAS gateway");
        check(RoutingMode.resolve("zerotier","0123456789abcdef").equals(RoutingMode.ZEROTIER_ONLY) && RoutingMode.resolve("gateway","").equals(RoutingMode.NAS_GATEWAY),"a stored choice always wins");
        check(!RoutingMode.usesNasGateway(null,"") && RoutingMode.usesNasGateway(null,"0123456789abcdef") && !RoutingMode.usesNasGateway("zerotier","0123456789abcdef"),"usesNasGateway follows resolve");

        List<EthernetBridge.Route> routes=EthernetBridge.managedRoutes(LOCAL,24,Arrays.asList(
            new int[]{0xc0a80100,24,NAS},          // home LAN via NAS
            new int[]{0xc0a80180,25,ROUTER},       // more specific via another member
            new int[]{0,0,NAS},                    // default route: ignored
            new int[]{0xac100000,16,0x0b000001},   // off-link next hop: ignored
            new int[]{0xac110000,16,LOCAL}));      // via ourselves: ignored
        check(routes.size()==2,"only on-link, non-default managed routes are used");
        check(EthernetBridge.format(routes.get(0)).equals("192.168.1.0/24") && EthernetBridge.format(routes.get(1)).equals("192.168.1.128/25"),"route formatting");

        ArrayList<byte[]> arp=new ArrayList<>();
        EthernetBridge zt=new EthernetBridge(CLIENT,LOCAL,24,0,(m,t,d)->{ if(t==0x0806) arp.add(d); },routes);
        zt.outbound(packet(0x08080808),1000);
        check(arp.isEmpty(),"internet traffic must never enter ZeroTier without a default route");
        zt.outbound(packet(0xc0a80114),1000);
        check(arp.size()==1 && EthernetBridge.ip(arp.get(0),24)==NAS,"managed route next hop");
        zt.outbound(packet(0xc0a801c8),1000);
        check(arp.size()==2 && EthernetBridge.ip(arp.get(1),24)==ROUTER,"longest prefix wins");
        zt.outbound(packet(LOCAL),1000);check(arp.size()==2,"never route to ourselves");
        check(zt.nextHop(0x0a000022)==0x0a000022 && zt.nextHop(0x01010101)==0,"subnet direct, everything else dropped");
        EthernetBridge full=new EthernetBridge(CLIENT,LOCAL,24,NAS,(m,t,d)->{});
        check(full.nextHop(0x08080808)==NAS,"NAS gateway mode unchanged");
        check(EthernetBridge.maskOf(0)==0 && EthernetBridge.maskOf(32)==-1 && EthernetBridge.maskOf(24)==0xffffff00,"mask bounds");

        ConnectionHealth h=new ConnectionHealth(); long epoch=h.epoch();
        check(h.accept(epoch,true,false,false) && h.connected(),"ZeroTier only needs just the NAS check");
        check(h.accept(epoch,false,false,false) && !h.connected(),"NAS failure is still a failure");
        check(h.accept(epoch,true,false,true) && !h.connected(),"NAS gateway still requires internet");

        HomeNetworkSettings.validate(true,"Home","",0,false);
        try { HomeNetworkSettings.validate(true,"Home","",0,true); throw new AssertionError("proxy fields required in gateway mode"); }
        catch(IllegalArgumentException expected) {}
        try { HomeNetworkSettings.validate(true," ","",0,false); throw new AssertionError("SSID still required"); }
        catch(IllegalArgumentException expected) {}
        System.out.println("PASS routing mode defaults (new: ZeroTier only; configured legacy: NAS gateway; stored choice wins), managed route filtering, no default route, longest prefix, NAS-only health, home validation");
    }
}
