using System;
using System.ComponentModel;
using System.Runtime.InteropServices;

namespace LV01 {
    public static class SleepControl {
        [StructLayout(LayoutKind.Sequential)]
        private struct LastInput { public uint Size; public uint Tick; }
        [StructLayout(LayoutKind.Sequential)]
        private struct Subscription { public LidCallback Callback; public IntPtr Context; }
        private delegate uint LidCallback(IntPtr context, uint type, IntPtr setting);

        [DllImport("user32.dll")]
        private static extern bool GetLastInputInfo(ref LastInput info);
        [DllImport("user32.dll")]
        private static extern IntPtr SendMessage(IntPtr window, uint message, IntPtr wParam, IntPtr lParam);
        [DllImport("kernel32.dll")]
        private static extern uint SetThreadExecutionState(uint flags);
        [DllImport("powrprof.dll")]
        private static extern byte GetPwrCapabilities(byte[] capabilities);
        [DllImport("powrprof.dll", SetLastError = true)]
        private static extern byte SetSuspendState(byte hibernate, byte force, byte disableWake);
        [DllImport("powrprof.dll")]
        private static extern uint PowerSettingRegisterNotification(ref Guid setting, uint flags, ref Subscription recipient, out IntPtr handle);

        private static Guid lidSetting = new Guid("BA3E0F4D-B817-4094-A2D1-D56379E6A0F3");
        // Windows keeps calling this for the life of the process, so it must never be collected.
        private static readonly LidCallback lidCallback = OnLidChanged;
        private static IntPtr lidHandle;
        private static volatile int lid = -1;

        // 0 closed, 1 open, -1 not reported (no lid).
        public static int LidState { get { return lid; } }

        public static void WatchLid() {
            if (lidHandle != IntPtr.Zero) return;
            var recipient = new Subscription { Callback = lidCallback };
            uint error = PowerSettingRegisterNotification(ref lidSetting, 2, ref recipient, out lidHandle);
            if (error != 0) throw new Win32Exception((int)error);
        }

        private static uint OnLidChanged(IntPtr context, uint type, IntPtr setting) {
            // POWERBROADCAST_SETTING: 16-byte GUID, 4-byte length, then the value.
            if (setting != IntPtr.Zero) lid = Marshal.ReadInt32(setting, 20);
            return 0;
        }

        public static double IdleMinutes() {
            var info = new LastInput { Size = 8 };
            if (!GetLastInputInfo(ref info)) return 0;
            return unchecked((uint)Environment.TickCount - info.Tick) / 60000.0;
        }

        // Resets the system and display idle timers once; call repeatedly. On battery, Modern Standby cancels a
        // continuous request five minutes after the sleep timeout, so the timeout must never be reached.
        public static void HoldAwake() {
            if (SetThreadExecutionState(3) == 0) throw new InvalidOperationException("Windows could not keep the laptop awake.");
        }

        public static bool ModernStandby {
            get {
                var capabilities = new byte[256];
                return GetPwrCapabilities(capabilities) != 0 && capabilities[20] != 0; // AoAc
            }
        }

        // Modern Standby has no suspend call: turning the screen off is what starts it.
        public static void Sleep(IntPtr window) {
            if (ModernStandby) SendMessage(window, 0x0112, new IntPtr(0xF170), new IntPtr(2));
            else if (SetSuspendState(0, 0, 0) == 0) throw new Win32Exception();
        }
    }
}
