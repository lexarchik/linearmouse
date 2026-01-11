// MIT License
// Copyright (c) 2021-2025 LinearMouse

import SwiftUI

struct ButtonMappingEditSheet: View {
    @Binding var isPresented: Bool

    @ObservedObject private var state: ButtonsSettingsState = .shared

    @Binding var mapping: Scheme.Buttons.Mapping
    let completion: ((Scheme.Buttons.Mapping) -> Void)?

    @State private var mode: Mode

    init(
        isPresented: Binding<Bool>,
        mapping: Binding<Scheme.Buttons.Mapping>,
        mode: Mode = .edit,
        completion: ((Scheme.Buttons.Mapping) -> Void)?
    ) {
        _isPresented = isPresented
        _mapping = mapping
        self.completion = completion
        self.mode = mode
    }

    var body: some View {
        VStack(spacing: 20) {
            Form {
                Group {
                    if mode == .edit {
                        ButtonMappingButtonDescription<EmptyView>(mapping: mapping)
                    } else {
                        ButtonMappingButtonRecorder(mapping: $mapping, autoStartRecording: mode == .create)
                    }
                }
                .formLabel(Text("Mouse button"))

                if !valid, conflicted {
                    Text("The mouse button is already assigned.")
                        .foregroundColor(.red)
                        .controlSize(.small)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if !valid, mapping.button == 0, mapping.modifierFlags.isEmpty {
                    Text("Assigning an action to the left button without any modifier keys is not allowed.")
                        .foregroundColor(.red)
                        .controlSize(.small)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if valid {
                    ButtonMappingAction(action: $mapping.action.default(.arg0(.auto)))

                    if mapping.button != nil {
                        Toggle(isOn: $mapping.repeat.default(false)) {
                            Text("Repeat on hold")
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Toggle(isOn: Binding(
                                get: { (mapping.debounce ?? 0) > 0 },
                                set: { mapping.debounce = $0 ? 300 : 0 }
                            )) {
                                Text("Debounce action")
                            }

                            if (mapping.debounce ?? 0) > 0 {
                                HStack(spacing: 8) {
                                    Text("Timeout:")
                                        .font(.caption)

                                    Slider(
                                        value: Binding(
                                            get: { Double(mapping.debounce ?? 300) },
                                            set: { mapping.debounce = Int($0) }
                                        ),
                                        in: 50 ... 2000,
                                        step: 50
                                    )

                                    TextField(
                                        "",
                                        value: $mapping.debounce.default(300),
                                        formatter: NumberFormatter.debounceFormatter
                                    )
                                    .textFieldStyle(.roundedBorder)
                                    .multilineTextAlignment(.trailing)
                                    .frame(width: 60)

                                    Text("ms")
                                        .font(.caption)
                                }
                            }
                        }
                    }
                }
            }

            HStack(spacing: 8) {
                Spacer()

                Button("Cancel") {
                    isPresented = false
                }

                Button(mode == .create ? "Create" : "OK") {
                    isPresented = false
                    mode = .edit
                    completion?(mapping)
                }
                .disabled(!valid)
                .asDefaultAction()
            }
        }
        .padding()
        .frame(width: 400)
    }
}

extension ButtonMappingEditSheet {
    enum Mode {
        case edit, create
    }

    var conflicted: Bool {
        guard mode == .create else {
            return false
        }

        return !state.mappings.allSatisfy { !mapping.conflicted(with: $0) }
    }

    var valid: Bool {
        mapping.valid && !conflicted
    }
}

extension NumberFormatter {
    static var debounceFormatter: NumberFormatter {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        formatter.minimum = 50
        formatter.maximum = 2000
        return formatter
    }
}
