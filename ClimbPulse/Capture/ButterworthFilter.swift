//
//  ButterworthFilter.swift
//  ClimbPulse
//
//  Keeps one band of frequencies. It runs forwards and backwards, so it moves nothing in time.
//  Gives the same values as butter and filtfilt in SciPy.
//

import Foundation

nonisolated struct ButterworthFilter: Sendable {
    
    /// One pair of poles. Each section also blocks 0 Hz and half the sample rate.
    private struct Section {
        let a1: Double
        let a2: Double
    }
    
    private let sections: [Section]
    private let gain: Double
    
    /// - Parameters:
    ///   - band: Hertz. At both ends, one run lets half of the power through.
    ///   - order: Even. Higher is steeper.
    init(band: ClosedRange<Double>, order: Int, sampleRate: Double) {
        precondition(order > 0 && order.isMultiple(of: 2), "Only even orders")
        
        // The bilinear transform bends the frequencies, so bend the band the other way first.
        let low = tan(.pi * band.lowerBound / sampleRate)
        let high = tan(.pi * band.upperBound / sampleRate)
        let width = high - low
        let center = Complex(low * high)
        
        var sections: [Section] = []
        var gain = 1.0
        for index in 0..<order / 2 {
            // A pole of the low-pass. It becomes two poles of the band-pass.
            // The mirrored poles below the real axis are part of the sections.
            let angle = Double.pi * Double(order + 1 + 2 * index) / Double(2 * order)
            let pole = Complex(cos(angle) * width, sin(angle) * width)
            let root = (pole * pole - Complex(4) * center).squareRoot
            for analog in [(pole + root) / Complex(2), (pole - root) / Complex(2)] {
                let digital = (Complex(1) + analog) / (Complex(1) - analog)
                sections.append(Section(a1: -2 * digital.real, a2: digital.squaredSize))
            }
            gain *= width * width / (Complex(1) - pole + center).squaredSize
        }
        self.sections = sections
        self.gain = gain
    }
    
    /// A signal that is not longer than the piece added at each end gives zeros.
    func callAsFunction(_ signal: [Double]) -> [Double] {
        let margin = 3 * (2 * sections.count + 1)
        guard signal.count > margin else { return signal.map { _ in 0 } }
        
        // Continue the signal at both ends, turned around the end point, so that it does not ring there.
        let last = signal.count - 1
        let before = (1...margin).reversed().map { 2 * signal[0] - signal[$0] }
        let after = (1...margin).map { 2 * signal[last] - signal[last - $0] }
        let forwards = run(over: before + signal + after)
        let both = run(over: forwards.reversed())
        return Array(both.reversed()[margin...margin + last])
    }
    
    private func run(over signal: [Double]) -> [Double] {
        var values = signal.map { gain * $0 }
        for section in sections {
            // Start as if the first value had been there for ever. That makes the first result 0.
            var state1 = -values[0]
            var state2 = state1
            for position in values.indices {
                let input = values[position]
                let output = input + state1
                state1 = state2 - section.a1 * output
                state2 = -input - section.a2 * output
                values[position] = output
            }
        }
        return values
    }
}

/// Just enough complex arithmetic for the poles of a filter.
private nonisolated struct Complex {
    let real: Double
    let imaginary: Double
    
    init(_ real: Double, _ imaginary: Double = 0) {
        self.real = real
        self.imaginary = imaginary
    }
    
    var squaredSize: Double { real * real + imaginary * imaginary }
    
    var squareRoot: Complex {
        let size = squaredSize.squareRoot()
        let half = ((size - real) / 2).squareRoot()
        return Complex(((size + real) / 2).squareRoot(), imaginary < 0 ? -half : half)
    }
    
    static func + (a: Complex, b: Complex) -> Complex { Complex(a.real + b.real, a.imaginary + b.imaginary) }
    static func - (a: Complex, b: Complex) -> Complex { Complex(a.real - b.real, a.imaginary - b.imaginary) }
    
    static func * (a: Complex, b: Complex) -> Complex {
        Complex(a.real * b.real - a.imaginary * b.imaginary, a.real * b.imaginary + a.imaginary * b.real)
    }
    
    static func / (a: Complex, b: Complex) -> Complex {
        let product = a * Complex(b.real, -b.imaginary)
        return Complex(product.real / b.squaredSize, product.imaginary / b.squaredSize)
    }
}
