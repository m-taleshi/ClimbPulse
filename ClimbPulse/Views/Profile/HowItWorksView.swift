//
//  HowItWorksView.swift
//  ClimbPulse
//

import SwiftUI

/// The method, its limits, and where the data goes, in plain words.
struct HowItWorksView: View {
    /// True in a sheet, which needs its own way out.
    var showsClose = false
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                topic("Light through a finger", """
                    The flash shines into your fingertip, and the camera measures its brightness about 30 times a \
                    second. With each heartbeat more blood flows in and lets a little less light through.
                    """)
                topic("From light to heart rate", """
                    ClimbPulse filters the brightness, finds every beat, and measures the time between beats. The \
                    result is the average over the whole recording. The number you see while measuring covers the \
                    last 10 seconds.
                    """)
                topic("Good or noisy signal", """
                    A signal is good when at least four of five beats come at a regular distance. The label tells how \
                    clean the recording was, and not how close the number is to your true heart rate.
                    
                    When a signal is too noisy to count the beats, ClimbPulse uses the method of our stair-test \
                    research. It reads many short pieces of the recording and takes the middle of their heart rates. \
                    The result is shown only when the signal repeats like a pulse. The article about this method is \
                    not published yet.
                    """)
                topic("30 seconds or longer", """
                    A recording takes 30 seconds. With the timer on the Measure tab you can make it up to 3 minutes \
                    long, for example to see how your heart slows down after an activity. Compare takes the \
                    heart rate from the first 30 seconds, so that a long recording and a short one can be \
                    compared. Its plot from beat to beat shows the whole recording.
                    """)
                topic("Before and after", """
                    A test shows how far an activity raises your heart rate. Measure as soon as you stop, because \
                    the heart rate falls quickly. To compare tests with each other, do the same activity at the \
                    same pace, such as four to six floors of the same stairs. If you go up during a short activity, \
                    the barometer in your iPhone measures the height.
                    """)
                topic("How hard it was", """
                    With the birth month in your profile, Compare tells how hard an activity was for your heart, from \
                    very light to near maximal. It looks at how far your heart rate went on its way from before the \
                    activity to the highest one expected at your age. This is a rough estimate.
                    """)
                topic("What it cannot do", """
                    ClimbPulse is a research app and not a medical device. It has not been compared with an ECG in a \
                    study. Movement, cold fingers, pressing too hard, and an irregular heartbeat can all give a wrong \
                    number. Do not use it for a diagnosis or a treatment. Talk to a doctor about your health, and get \
                    help at once if you have chest pain, faint, or cannot breathe well.
                    """)
                topic("Your data", """
                    Your measurements are stored on this iPhone, and in its backup if you make one. ClimbPulse has no \
                    account and sends nothing. A result leaves the phone only when you share or export it yourself. \
                    The camera picture is never saved.
                    """)
                topic("The original app", """
                    The idea of the stair test comes from Porrastesti, an app and research project of the University \
                    of Jyväskylä (JYU) in Finland. ClimbPulse is a separate, open-source version by Mansour Taleshi. \
                    It is not the version developed by JYU, and it may differ from it.
                    """)
                VStack(alignment: .leading, spacing: 16) {
                    Link("Read the full method", destination: AppLink.website)
                    Link("Stair-test method on GitHub", destination: AppLink.stairTestMethod)
                    Link("About Porrastesti, in Finnish", destination: AppLink.originalApp)
                }
                .font(.headline)
                .underline()
            }
            .foregroundStyle(Color.ink)
            .readableColumn()
            .padding(.vertical, 16)
        }
        .pageBackground()
        .pageTitle("How It Works")
        .toolbar {
            if showsClose {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
        }
        .tint(.ink)
    }
    
    private func topic(_ title: String, _ text: String) -> some View {
        PageSection(title: title) {
            Text(text)
                .foregroundStyle(Color.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

#Preview {
    NavigationStack { HowItWorksView(showsClose: true) }
}
