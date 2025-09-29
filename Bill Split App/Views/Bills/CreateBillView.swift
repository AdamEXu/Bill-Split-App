//
//  CreateBillView.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import SwiftUI

/// Comprehensive view for creating bills with all split methods
struct CreateBillView: View {
    let groupId: String
    @StateObject private var viewModel: CreateBillViewModel
    @Environment(\.dismiss) private var dismiss

    // Optional callback to refresh parent view
    var onBillCreated: (() -> Void)?

    // Control whether to show cancel button (for sheet presentation)
    var showCancelButton: Bool = false

    init(groupId: String, receiptData: ReceiptData? = nil, editingBill: Bill? = nil, onBillCreated: (() -> Void)? = nil, showCancelButton: Bool = false) {
        self.groupId = groupId
        self._viewModel = StateObject(wrappedValue: CreateBillViewModel(groupId: groupId, receiptData: receiptData, editingBill: editingBill))
        self.onBillCreated = onBillCreated
        self.showCancelButton = showCancelButton
    }
    
    var body: some View {
        NavigationView {
            Form {
                // Basic Bill Information
                Section("Bill Details") {
                    TextField("Bill Title", text: $viewModel.title)
                        .textInputAutocapitalization(.words)
                    
                    TextField("Description (Optional)", text: $viewModel.description, axis: .vertical)
                        .lineLimit(2...4)
                        .textInputAutocapitalization(.sentences)
                }
                
                // Amount Section with Mobile-Friendly Controls
                Section("Amount") {
                    // Subtotal with Quick Amount Buttons
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Subtotal")
                                .fontWeight(.medium)
                            Spacer()
                            Text(viewModel.subtotal, format: .currency(code: "USD"))
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)
                        }

                        // Quick amount buttons
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 8) {
                            ForEach([5, 10, 25, 50, 100], id: \.self) { amount in
                                Button("$\(amount)") {
                                    viewModel.subtotal = Double(amount)
                                    // Add haptic feedback
                                    let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                                    impactFeedback.impactOccurred()
                                }
                                .buttonStyle(.bordered)
                                .font(.caption)
                            }
                        }

                        // Subtotal slider
                        VStack(spacing: 4) {
                            Slider(value: $viewModel.subtotal, in: 0...500, step: 0.50) {
                                Text("Subtotal")
                            } minimumValueLabel: {
                                Text("$0")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            } maximumValueLabel: {
                                Text("$500")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            .accentColor(.blue)

                            HStack {
                                Button("-") {
                                    viewModel.subtotal = max(0, viewModel.subtotal - 1)
                                    let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                                    impactFeedback.impactOccurred()
                                }
                                .buttonStyle(.bordered)
                                .font(.title2)

                                Spacer()

                                Button("+") {
                                    viewModel.subtotal = min(500, viewModel.subtotal + 1)
                                    let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                                    impactFeedback.impactOccurred()
                                }
                                .buttonStyle(.bordered)
                                .font(.title2)
                            }
                        }
                    }

                    // Tax with percentage slider
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Tax")
                                .fontWeight(.medium)
                            Spacer()
                            Text(viewModel.taxAmount, format: .currency(code: "USD"))
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)
                        }

                        let taxPercentage = viewModel.subtotal > 0 ? (viewModel.taxAmount / viewModel.subtotal) * 100 : 0

                        VStack(spacing: 4) {
                            HStack {
                                Text("Tax Rate: \(taxPercentage, specifier: "%.1f")%")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                            }

                            Slider(value: Binding(
                                get: { taxPercentage },
                                set: { newPercentage in
                                    viewModel.taxAmount = viewModel.subtotal * (newPercentage / 100)
                                }
                            ), in: 0...15, step: 0.25) {
                                Text("Tax Rate")
                            } minimumValueLabel: {
                                Text("0%")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            } maximumValueLabel: {
                                Text("15%")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            .accentColor(.orange)
                        }
                    }

                    // Tip with percentage slider and quick buttons
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Tip")
                                .fontWeight(.medium)
                            Spacer()
                            Text(viewModel.tipAmount, format: .currency(code: "USD"))
                                .fontWeight(.semibold)
                                .foregroundColor(.green)
                        }

                        // Quick tip percentage buttons
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                            ForEach([15, 18, 20, 25], id: \.self) { percentage in
                                Button("\(percentage)%") {
                                    viewModel.tipAmount = viewModel.subtotal * (Double(percentage) / 100)
                                    let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
                                    impactFeedback.impactOccurred()
                                }
                                .buttonStyle(.bordered)
                                .font(.caption)
                                .tint(.green)
                            }
                        }

                        let tipPercentage = viewModel.subtotal > 0 ? (viewModel.tipAmount / viewModel.subtotal) * 100 : 0

                        VStack(spacing: 4) {
                            HStack {
                                Text("Tip Rate: \(tipPercentage, specifier: "%.1f")%")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                            }

                            Slider(value: Binding(
                                get: { tipPercentage },
                                set: { newPercentage in
                                    viewModel.tipAmount = viewModel.subtotal * (newPercentage / 100)
                                }
                            ), in: 0...30, step: 0.5) {
                                Text("Tip Rate")
                            } minimumValueLabel: {
                                Text("0%")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            } maximumValueLabel: {
                                Text("30%")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            .accentColor(.green)
                        }
                    }

                    // Total with prominent display
                    HStack {
                        Text("Total")
                            .font(.title3)
                            .fontWeight(.bold)
                        Spacer()
                        Text(viewModel.totalAmount, format: .currency(code: "USD"))
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                    }
                    .padding(.vertical, 4)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                }
                
                // Split Method Selection with Icon Grid
                Section("How Should We Split This?") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 16) {
                        ForEach(SplitMethod.allCases, id: \.self) { method in
                            SplitMethodCard(
                                method: method,
                                isSelected: viewModel.splitMethod == method,
                                onTap: {
                                    viewModel.splitMethod = method
                                    viewModel.splitMethodChanged()
                                    // Add haptic feedback
                                    let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
                                    impactFeedback.impactOccurred()
                                }
                            )
                        }
                    }
                    .padding(.vertical, 8)
                }
                
                // Participants Selection with Native Toggles
                Section("Who's Splitting This Bill?") {
                    if viewModel.availableMembers.isEmpty {
                        HStack {
                            ProgressView()
                                .scaleEffect(0.8)
                            Text("Loading members...")
                                .foregroundColor(.secondary)
                        }
                    } else {
                        ForEach(viewModel.availableMembers) { member in
                            HStack(spacing: 12) {
                                // Profile circle with initials
                                Circle()
                                    .fill(Color.blue.gradient)
                                    .frame(width: 36, height: 36)
                                    .overlay(
                                        Text(String(member.displayName.prefix(1)).uppercased())
                                            .font(.system(size: 16, weight: .semibold))
                                            .foregroundColor(.white)
                                    )

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(member.displayName)
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                    Text(member.email)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }

                                Spacer()

                                // Checkmark instead of toggle switch
                                if viewModel.selectedParticipants.contains(member.id) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.title2)
                                        .foregroundColor(.green)
                                } else {
                                    Image(systemName: "circle")
                                        .font(.title2)
                                        .foregroundColor(.gray.opacity(0.4))
                                }
                            }
                            .padding(.vertical, 6)
                            .contentShape(Rectangle()) // Make entire row tappable
                            .onTapGesture {
                                viewModel.toggleParticipant(member.id)
                                // Add haptic feedback
                                let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                                impactFeedback.impactOccurred()
                            }
                        }

                        // Selection summary
                        if !viewModel.selectedParticipants.isEmpty {
                            HStack {
                                Image(systemName: "person.2.fill")
                                    .foregroundColor(.blue)
                                Text("\(viewModel.selectedParticipants.count) people selected")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                            }
                            .padding(.top, 4)
                        }
                    }
                }
                
                // Split Method Specific Sections
                switch viewModel.splitMethod {
                case .equal:
                    if !viewModel.selectedParticipants.isEmpty {
                        Section("Equal Split Preview") {
                            let amountPerPerson = viewModel.totalAmount / Double(viewModel.selectedParticipants.count)
                            Text("Each person pays: \(amountPerPerson, format: .currency(code: "USD"))")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                case .custom:
                    Section("Custom Amounts") {
                        ForEach(viewModel.selectedParticipantMembers) { member in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(member.displayName)
                                        .font(.subheadline)
                                        .fontWeight(.medium)

                                    Spacer()

                                    Text(viewModel.customAmounts[member.id] ?? 0.0, format: .currency(code: "USD"))
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.blue)
                                }

                                // Slider for custom amount
                                Slider(value: Binding(
                                    get: { viewModel.customAmounts[member.id] ?? 0.0 },
                                    set: { newValue in
                                        viewModel.customAmounts[member.id] = newValue
                                    }
                                ), in: 0...viewModel.totalAmount, step: 0.25) {
                                    Text("\(member.displayName) Amount")
                                } minimumValueLabel: {
                                    Text("$0")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                } maximumValueLabel: {
                                    Text(viewModel.totalAmount, format: .currency(code: "USD"))
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                                .accentColor(.blue)

                                // Quick amount buttons
                                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 6) {
                                    let quickAmounts = [
                                        viewModel.totalAmount * 0.25,
                                        viewModel.totalAmount * 0.33,
                                        viewModel.totalAmount * 0.5,
                                        viewModel.totalAmount * 0.67
                                    ]

                                    ForEach(Array(zip(quickAmounts, ["25%", "33%", "50%", "67%"])), id: \.1) { amount, label in
                                        Button(label) {
                                            viewModel.customAmounts[member.id] = amount
                                            let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                                            impactFeedback.impactOccurred()
                                        }
                                        .buttonStyle(.bordered)
                                        .font(.caption2)
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        }

                        // Summary with visual indicator
                        let customTotal = viewModel.customAmounts.values.reduce(0, +)
                        let difference = viewModel.totalAmount - customTotal

                        VStack(spacing: 8) {
                            HStack {
                                Text("Assigned")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(customTotal, format: .currency(code: "USD"))
                                    .font(.caption)
                                    .fontWeight(.medium)
                            }

                            if abs(difference) > 0.01 {
                                HStack {
                                    Text("Remaining")
                                        .font(.caption)
                                        .fontWeight(.medium)
                                    Spacer()
                                    Text(difference, format: .currency(code: "USD"))
                                        .font(.caption)
                                        .fontWeight(.medium)
                                        .foregroundColor(difference > 0 ? .orange : .red)
                                }

                                // Progress bar
                                ProgressView(value: customTotal, total: viewModel.totalAmount)
                                    .progressViewStyle(LinearProgressViewStyle(tint: difference > 0 ? .orange : .red))
                            } else {
                                HStack {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                    Text("Perfect! All amounts assigned")
                                        .font(.caption)
                                        .foregroundColor(.green)
                                    Spacer()
                                }
                            }
                        }
                        .padding(.top, 8)
                    }
                    
                case .percentage:
                    Section("Percentage Split") {
                        ForEach(viewModel.selectedParticipantMembers) { member in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(member.displayName)
                                        .font(.subheadline)
                                        .fontWeight(.medium)

                                    Spacer()

                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text("\(viewModel.percentages[member.id] ?? 0.0, specifier: "%.1f")%")
                                            .font(.subheadline)
                                            .fontWeight(.semibold)
                                            .foregroundColor(.purple)

                                        let amount = viewModel.totalAmount * ((viewModel.percentages[member.id] ?? 0.0) / 100)
                                        Text(amount, format: .currency(code: "USD"))
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }

                                // Percentage slider
                                Slider(value: Binding(
                                    get: { viewModel.percentages[member.id] ?? 0.0 },
                                    set: { newValue in
                                        viewModel.percentages[member.id] = newValue
                                    }
                                ), in: 0...100, step: 1) {
                                    Text("\(member.displayName) Percentage")
                                } minimumValueLabel: {
                                    Text("0%")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                } maximumValueLabel: {
                                    Text("100%")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                                .accentColor(.purple)

                                // Quick percentage buttons
                                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 6) {
                                    ForEach([10, 20, 25, 33, 50], id: \.self) { percentage in
                                        Button("\(percentage)%") {
                                            viewModel.percentages[member.id] = Double(percentage)
                                            let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                                            impactFeedback.impactOccurred()
                                        }
                                        .buttonStyle(.bordered)
                                        .font(.caption2)
                                        .tint(.purple)
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        }

                        // Percentage summary with visual indicator
                        let totalPercentage = viewModel.percentages.values.reduce(0, +)
                        let percentageDifference = 100.0 - totalPercentage

                        VStack(spacing: 8) {
                            HStack {
                                Text("Total Assigned")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text("\(totalPercentage, specifier: "%.1f")%")
                                    .font(.caption)
                                    .fontWeight(.medium)
                            }

                            if abs(percentageDifference) > 0.01 {
                                HStack {
                                    Text("Remaining")
                                        .font(.caption)
                                        .fontWeight(.medium)
                                    Spacer()
                                    Text("\(percentageDifference, specifier: "%.1f")%")
                                        .font(.caption)
                                        .fontWeight(.medium)
                                        .foregroundColor(percentageDifference > 0 ? .orange : .red)
                                }

                                // Progress bar
                                ProgressView(value: totalPercentage, total: 100)
                                    .progressViewStyle(LinearProgressViewStyle(tint: percentageDifference > 0 ? .orange : .red))
                            } else {
                                HStack {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                    Text("Perfect! 100% assigned")
                                        .font(.caption)
                                        .foregroundColor(.green)
                                    Spacer()
                                }
                            }

                            // Auto-distribute button
                            if viewModel.selectedParticipants.count > 1 {
                                Button("Auto-Distribute Equally") {
                                    let equalPercentage = 100.0 / Double(viewModel.selectedParticipants.count)
                                    for participantId in viewModel.selectedParticipants {
                                        viewModel.percentages[participantId] = equalPercentage
                                    }
                                    let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
                                    impactFeedback.impactOccurred()
                                }
                                .buttonStyle(.bordered)
                                .font(.caption)
                                .tint(.purple)
                            }
                        }
                        .padding(.top, 8)
                    }
                    
                case .itemized:
                    Section("Items") {
                        ForEach(viewModel.items.indices, id: \.self) { index in
                            ItemRowView(
                                item: $viewModel.items[index],
                                availableMembers: viewModel.availableMembers,
                                onToggleParticipant: { participantId in
                                    viewModel.toggleItemParticipant(participantId, for: index)
                                },
                                onToggleAll: {
                                    viewModel.toggleAllParticipants(for: index)
                                },
                                assignedParticipants: viewModel.getAssignedParticipants(for: index)
                            )
                        }
                        .onDelete { indexSet in
                            for index in indexSet.sorted(by: >) {
                                viewModel.removeItem(at: index)
                            }
                        }

                        Button("Add Item") {
                            viewModel.addItem()
                        }
                        .foregroundColor(.blue)
                    }
                }
                
                // Error Display
                if let errorMessage = viewModel.errorMessage {
                    Section {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.red)
                            Text(errorMessage)
                                .foregroundColor(.red)
                        }
                    }
                }
            }
            .navigationTitle(viewModel.isEditingMode ? "Edit Bill" : "New Bill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // Only show Cancel button when explicitly requested (for sheet presentation)
                if showCancelButton {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Cancel") {
                            dismiss()
                        }
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(viewModel.isEditingMode ? "Update" : "Create") {
                        Task {
                            let success = await viewModel.createBill()
                            if success {
                                onBillCreated?() // Notify parent to refresh
                                dismiss()
                            }
                        }
                    }
                    .disabled(!viewModel.isValid || viewModel.isLoading)
                }
            }
            .overlay {
                if viewModel.isLoading {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                    
                    VStack {
                        ProgressView()
                        Text("Creating bill...")
                            .font(.subheadline)
                            .padding(.top, 8)
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(12)
                }
            }
        }
        .task {
            await viewModel.loadGroupMembers()
        }
    }
}

/// Enhanced item row view with better spacing and participant assignment
struct ItemRowView: View {
    @Binding var item: BillItemInput
    let availableMembers: [User]
    let onToggleParticipant: (String) -> Void
    let onToggleAll: () -> Void
    let assignedParticipants: [User]

    @State private var showingParticipantPicker = false

    var body: some View {
        VStack(spacing: 16) {
            // Main item info
            VStack(spacing: 12) {
                // Name and price row
                HStack(spacing: 12) {
                    TextField("Item name", text: $item.name)
                        .textFieldStyle(.roundedBorder)
                        .font(.subheadline)

                    TextField("0.00", value: $item.price, format: .currency(code: "USD"))
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.decimalPad)
                        .frame(width: 90)
                        .font(.subheadline)
                }

                // Quantity and sharing controls
                HStack(spacing: 16) {
                    // Quantity stepper
                    HStack(spacing: 8) {
                        Text("Qty:")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Stepper(value: $item.quantity, in: 1...10) {
                            Text("\(item.quantity)")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .frame(minWidth: 20)
                        }
                        .labelsHidden()
                    }

                    Spacer()

                    // Total price display
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Total")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Text(item.price * Double(item.quantity), format: .currency(code: "USD"))
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                    }
                }
            }

            // Participant assignment section
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Who ordered this?")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)

                    Spacer()

                    // Toggle all button
                    Button(action: onToggleAll) {
                        HStack(spacing: 4) {
                            Image(systemName: assignedParticipants.count == availableMembers.count ? "person.2.fill" : "person.2")
                                .font(.caption)
                            Text(assignedParticipants.count == availableMembers.count ? "All" : "None")
                                .font(.caption2)
                        }
                        .foregroundColor(.blue)
                    }

                    Toggle("Shared by all", isOn: $item.isShared)
                        .font(.caption)
                        .toggleStyle(SwitchToggleStyle(tint: .blue))
                }

                if !item.isShared {
                    // Show assigned participants with ability to remove
                    if assignedParticipants.isEmpty {
                        HStack {
                            Image(systemName: "person.slash")
                                .foregroundColor(.orange)
                            Text("No one assigned - tap 'All' or 'Shared by all'")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 8)
                        .background(Color(.systemGray6))
                        .cornerRadius(6)
                    } else {
                        // Show assigned participants as removable chips
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 8) {
                            ForEach(assignedParticipants) { participant in
                                HStack(spacing: 8) {
                                    Circle()
                                        .fill(Color.green)
                                        .frame(width: 24, height: 24)
                                        .overlay(
                                            Text(String(participant.displayName.prefix(1)).uppercased())
                                                .font(.system(size: 10, weight: .semibold))
                                                .foregroundColor(.white)
                                        )

                                    Text(participant.displayName)
                                        .font(.caption)
                                        .fontWeight(.medium)
                                        .lineLimit(1)

                                    Spacer()

                                    Button(action: {
                                        onToggleParticipant(participant.id)
                                    }) {
                                        Image(systemName: "minus.circle.fill")
                                            .font(.caption)
                                            .foregroundColor(.red)
                                    }
                                }
                                .padding(.vertical, 6)
                                .padding(.horizontal, 8)
                                .background(Color(.systemGray6))
                                .cornerRadius(6)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    onToggleParticipant(participant.id)
                                }
                            }
                        }

                        // Show unassigned participants as addable
                        let unassignedParticipants = availableMembers.filter { member in
                            !assignedParticipants.contains { $0.id == member.id }
                        }

                        if !unassignedParticipants.isEmpty {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 8) {
                                ForEach(unassignedParticipants) { participant in
                                    HStack(spacing: 8) {
                                        Circle()
                                            .fill(Color.gray.opacity(0.3))
                                            .frame(width: 24, height: 24)
                                            .overlay(
                                                Text(String(participant.displayName.prefix(1)).uppercased())
                                                    .font(.system(size: 10, weight: .semibold))
                                                    .foregroundColor(.gray)
                                            )

                                        Text(participant.displayName)
                                            .font(.caption)
                                            .fontWeight(.medium)
                                            .foregroundColor(.secondary)
                                            .lineLimit(1)

                                        Spacer()

                                        Button(action: {
                                            onToggleParticipant(participant.id)
                                        }) {
                                            Image(systemName: "plus.circle.fill")
                                                .font(.caption)
                                                .foregroundColor(.green)
                                        }
                                    }
                                    .padding(.vertical, 6)
                                    .padding(.horizontal, 8)
                                    .background(Color(.systemGray6).opacity(0.5))
                                    .cornerRadius(6)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        onToggleParticipant(participant.id)
                                    }
                                }
                            }
                        }
                    }
                } else {
                    // Show that it's shared by all
                    HStack {
                        Image(systemName: "person.2.fill")
                            .foregroundColor(.blue)
                        Text("Shared by all participants")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 8)
                    .background(Color(.systemGray6))
                    .cornerRadius(6)
                }
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color(.systemGray4), lineWidth: 1)
        )
        .sheet(isPresented: $showingParticipantPicker) {
            ParticipantPickerView(
                availableMembers: availableMembers,
                selectedParticipants: Set(assignedParticipants.map { $0.id }),
                onToggleParticipant: onToggleParticipant
            )
        }
    }
}

/// Participant picker sheet for assigning items to specific people
struct ParticipantPickerView: View {
    let availableMembers: [User]
    let selectedParticipants: Set<String>
    let onToggleParticipant: (String) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            List {
                Section("Who ordered this item?") {
                    ForEach(availableMembers) { member in
                        HStack(spacing: 12) {
                            Circle()
                                .fill(Color.blue.gradient)
                                .frame(width: 36, height: 36)
                                .overlay(
                                    Text(String(member.displayName.prefix(1)).uppercased())
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(.white)
                                )

                            VStack(alignment: .leading, spacing: 2) {
                                Text(member.displayName)
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                Text(member.email)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            if selectedParticipants.contains(member.id) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                    .font(.title3)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            onToggleParticipant(member.id)
                            let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                            impactFeedback.impactOccurred()
                        }
                    }
                }
            }
            .navigationTitle("Assign Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

/// Beautiful card component for split method selection
struct SplitMethodCard: View {
    let method: SplitMethod
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            // Icon
            Image(systemName: method.systemImage)
                .font(.system(size: 32, weight: .medium))
                .foregroundColor(isSelected ? .white : .blue)
                .frame(width: 60, height: 60)
                .background(
                    Circle()
                        .fill(isSelected ? Color.blue : Color.blue.opacity(0.1))
                )

            // Title and description
            VStack(spacing: 4) {
                Text(method.displayName)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(isSelected ? .blue : .primary)

                Text(method.description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isSelected ? Color.blue.opacity(0.05) : Color(.systemBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(isSelected ? Color.blue : Color(.systemGray4), lineWidth: isSelected ? 2 : 1)
                )
        )
        .contentShape(Rectangle())
        .onTapGesture {
            onTap()
        }
        .scaleEffect(isSelected ? 1.02 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isSelected)
    }
}

#Preview {
    CreateBillView(groupId: "test-group-id")
}
