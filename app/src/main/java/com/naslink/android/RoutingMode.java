package com.naslink.android;

/** How traffic uses the tunnel. Device-local; never included in join codes. Must match iOS values. */
public final class RoutingMode {
    private RoutingMode() {}
    /** All IPv4 and DNS go through the NAS (mihomo) gateway. Default for existing installations. */
    public static final String NAS_GATEWAY="gateway";
    /** Only the ZeroTier subnet and controller-managed routes use the tunnel. */
    public static final String ZEROTIER_ONLY="zerotier";
    public static String normalize(String value) { return ZEROTIER_ONLY.equals(value)?ZEROTIER_ONLY:NAS_GATEWAY; }
    public static boolean usesNasGateway(String value) { return NAS_GATEWAY.equals(normalize(value)); }
}
