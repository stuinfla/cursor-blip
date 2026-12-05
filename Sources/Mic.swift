import Foundation
import CoreAudio

/// Detects when some other app is listening to a microphone (macOS Dictation, Wispr Flow,
/// a voice recorder, and so on). Asking macOS whether audio input is running needs no
/// permission, and Cursor Blip never records or hears any audio.
enum MicMonitor {
    private static let system = AudioObjectID(kAudioObjectSystemObject)

    private static func fourCC(_ s: String) -> UInt32 {
        s.utf8.reduce(UInt32(0)) { ($0 << 8) | UInt32($1) }
    }

    private static func address(_ selector: UInt32,
                                scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }

    /// Process ids of other apps that currently have audio input running.
    static func recordingPIDs() -> [pid_t] {
        if #available(macOS 14.2, *) {
            if let list = processesRecording() { return list }
        }
        return defaultInputBusy() ? [0] : []
    }

    static func inUse() -> Bool { !recordingPIDs().isEmpty }

    @available(macOS 14.2, *)
    private static func processesRecording() -> [pid_t]? {
        var addr = address(fourCC("prs#"))          // list of audio "process objects"
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &addr, 0, nil, &size) == noErr else { return nil }
        let n = Int(size) / MemoryLayout<AudioObjectID>.size
        if n == 0 { return [] }
        var ids = [AudioObjectID](repeating: 0, count: n)
        guard AudioObjectGetPropertyData(system, &addr, 0, nil, &size, &ids) == noErr else { return nil }

        let me = getpid()
        var found: [pid_t] = []
        for id in ids {
            var running: UInt32 = 0
            var sz = UInt32(MemoryLayout<UInt32>.size)
            var a = address(fourCC("piri"))         // "is running input"
            guard AudioObjectGetPropertyData(id, &a, 0, nil, &sz, &running) == noErr, running != 0 else { continue }
            var pid: pid_t = 0
            var psz = UInt32(MemoryLayout<pid_t>.size)
            var pa = address(fourCC("ppid"))        // the process id
            if AudioObjectGetPropertyData(id, &pa, 0, nil, &psz, &pid) == noErr {
                if pid == me { continue }
                found.append(pid)
            }
        }
        return found
    }

    /// Older macOS: look at the default input device, ignoring headsets that also play sound.
    private static func defaultInputBusy() -> Bool {
        var addr = address(kAudioHardwarePropertyDefaultInputDevice)
        var dev = AudioObjectID(0)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &addr, 0, nil, &size, &dev) == noErr, dev != 0 else { return false }

        var outAddr = address(kAudioDevicePropertyStreams, scope: kAudioObjectPropertyScopeOutput)
        var outSize: UInt32 = 0
        if AudioObjectGetPropertyDataSize(dev, &outAddr, 0, nil, &outSize) == noErr, outSize > 0 { return false }

        var runAddr = address(kAudioDevicePropertyDeviceIsRunningSomewhere)
        var running: UInt32 = 0
        var rsz = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(dev, &runAddr, 0, nil, &rsz, &running) == noErr else { return false }
        return running != 0
    }
}
