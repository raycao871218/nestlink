package com.naslink.android;

/** How traffic uses the tunnel. Device-local; never included in join codes. Must match iOS values. */
public final class RoutingMode {
    private RoutingMode() {}
    /** All IPv4 and DNS go through the NAS (mihomo) gateway. */
    public static final String NAS_GATEWAY="gateway";
    /** Only the ZeroTier subnet and controller-managed routes use the tunnel. Default for new installations. */
    public static final String ZEROTIER_ONLY="zerotier";
    /**
     * The effective mode. A stored choice always wins. Without one, a device that already has a
     * network configured predates this setting and keeps the NAS gateway it was using; a new
     * installation starts with ZeroTier only.
     */
    public static String resolve(String stored,String network) {
        if(NAS_GATEWAY.equals(stored) || ZEROTIER_ONLY.equals(stored)) return stored;
        return network!=null && !network.trim().isEmpty() ? NAS_GATEWAY : ZEROTIER_ONLY;
    }
    public static boolean usesNasGateway(String stored,String network) { return NAS_GATEWAY.equals(resolve(stored,network)); }
}
