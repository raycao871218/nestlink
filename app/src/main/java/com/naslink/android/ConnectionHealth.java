package com.naslink.android;

/** Rejects health results belonging to an earlier tunnel or physical network. Engine-thread confined. */
public final class ConnectionHealth {
    private long epoch;
    private boolean connected;
    public long epoch() { return epoch; }
    public void invalidate() { epoch++; connected=false; }
    public boolean accept(long generation, boolean lan, boolean internet) { return accept(generation,lan,internet,true); }
    /** ZeroTier-only mode does not route the internet through the tunnel, so only the NAS check counts. */
    public boolean accept(long generation, boolean lan, boolean internet, boolean requireInternet) {
        if(generation!=epoch) return false;
        connected=lan && (internet || !requireInternet);
        return true;
    }
    public boolean connected() { return connected; }
}
