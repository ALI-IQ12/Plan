package iq.school.khattati.plan;

final class NativeCore {
    static { System.loadLibrary("khattati"); }
    private NativeCore() {}
    static native String schedule(String request);
    static native boolean pdf(String directory, int width, int height, int count);
}
