import Foundation
import KairoEmulation
import Testing

/// Cuadros estéreo numerados: el izquierdo lleva los 16 bits bajos del número y el derecho,
/// los altos.
private func numbered(_ range: Range<Int>) -> [Int16] {
    range.flatMap { [Int16(truncatingIfNeeded: $0), Int16(truncatingIfNeeded: $0 >> 16)] }
}

private func number(_ samples: [Int16], frame: Int) -> Int {
    Int(UInt16(bitPattern: samples[2 * frame])) | Int(UInt16(bitPattern: samples[2 * frame + 1])) << 16
}

@Test func ringKeepsOrderAndWraps() {
    let ring = AudioRingBuffer(capacity: 6)
    #expect(ring.capacity == 8)
    var out = [Int16](repeating: 0, count: 32)

    let first = numbered(1..<6).withUnsafeBufferPointer { ring.write($0.baseAddress!, count: 5) }
    let read = out.withUnsafeMutableBufferPointer { ring.read(into: $0.baseAddress!, count: 3) }
    #expect(first == 5 && read == 3)
    let firstRead: [Int16] = Array(out[0..<6])
    #expect(firstRead == numbered(1..<4))

    // Estos 5 dan la vuelta al final del búfer.
    let second = numbered(6..<11).withUnsafeBufferPointer { ring.write($0.baseAddress!, count: 5) }
    #expect(second == 5 && ring.available == 7)
    let rest = out.withUnsafeMutableBufferPointer { ring.read(into: $0.baseAddress!, count: 16) }
    #expect(rest == 7)
    let secondRead: [Int16] = Array(out[0..<14])
    #expect(secondRead == numbered(4..<11))

    // Lleno: escribe solo lo que cabe.
    let tooMany = numbered(0..<10).withUnsafeBufferPointer { ring.write($0.baseAddress!, count: 10) }
    #expect(tooMany == 8 && ring.available == 8)
    ring.discardAll()
    #expect(ring.available == 0)
}

@Test func ringSurvivesTwoThreads() {
    let ring = AudioRingBuffer(capacity: 4096)
    let total = 1_000_000
    let finished = DispatchSemaphore(value: 0)
    let producer = Thread {
        var sent = 0
        var chunk = [Int16](repeating: 0, count: 2 * 700)
        while sent < total {
            let count = min(700, total - sent)
            for index in 0..<count {
                chunk[2 * index] = Int16(truncatingIfNeeded: sent + index)
                chunk[2 * index + 1] = Int16(truncatingIfNeeded: (sent + index) >> 16)
            }
            var done = 0
            while done < count {
                let written = chunk.withUnsafeBufferPointer {
                    ring.write($0.baseAddress! + 2 * done, count: count - done)
                }
                done += written
                if written == 0 { sched_yield() }
            }
            sent += count
        }
        finished.signal()
    }
    producer.start()

    var received = 0
    var inOrder = true
    var buffer = [Int16](repeating: 0, count: 2 * 512)
    while received < total {
        let got = buffer.withUnsafeMutableBufferPointer { ring.read(into: $0.baseAddress!, count: 512) }
        if got == 0 {
            sched_yield()
            continue
        }
        for frame in 0..<got where number(buffer, frame: frame) != received + frame {
            inOrder = false
        }
        received += got
    }
    finished.wait()
    #expect(inOrder && received == total && ring.available == 0)
}
