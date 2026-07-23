//
//  ResultReviewView.swift
//  CrateScanner
//
//  The post-capture screen. Shows the frozen 3D mesh (orbitable), the measured
//  dimensions in decimal inches, the crate size with an adjustable padding
//  slider, and export buttons that drop an STL/OBJ/USDZ into the share sheet.
//

import SwiftUI

struct ResultReviewView: View {
    @ObservedObject var viewModel: ScanViewModel

    /// The file currently queued for the share sheet, if any.
    @State private var shareURL: URL?
    @State private var exportError: String?

    var body: some View {
        VStack(spacing: 0) {
            // --- Orbitable 3D capture ---
            ZStack(alignment: .topLeading) {
                if let mesh = viewModel.capturedMesh {
                    MeshSceneView(mesh: mesh)
                        .background(Color(.secondarySystemBackground))
                } else {
                    Color(.secondarySystemBackground)
                }

                Text("Drag to rotate · pinch to zoom")
                    .font(.caption)
                    .padding(8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(12)
            }
            .frame(maxHeight: .infinity)

            // --- Dimensions + crate + export ---
            dimensionsPanel
        }
        .sheet(item: $shareURL) { url in
            ShareSheet(items: [url])
        }
        .alert("Export failed",
               isPresented: .constant(exportError != nil),
               actions: { Button("OK") { exportError = nil } },
               message: { Text(exportError ?? "") })
    }

    // MARK: Panel

    private var dimensionsPanel: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let result = viewModel.result {
                // Measured object
                VStack(alignment: .leading, spacing: 4) {
                    Text("Measured object")
                        .font(.caption).foregroundStyle(.secondary)
                    Text(result.rawSummary)
                        .font(.title3.monospacedDigit().weight(.semibold))
                    Text("L × W × H")
                        .font(.caption2).foregroundStyle(.tertiary)
                }

                // Crate (with padding)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Crate size")
                            .font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Text("+\(result.paddingInches, specifier: "%.1f")\" / side")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Text(result.crateSummary)
                        .font(.title3.monospacedDigit().weight(.semibold))
                        .foregroundStyle(.tint)

                    Slider(value: $viewModel.paddingInches, in: 0...6, step: 0.5)
                }
            }

            Divider()

            // Export
            Text("Export 3D file")
                .font(.caption).foregroundStyle(.secondary)
            HStack(spacing: 12) {
                ForEach(MeshExportFormat.allCases) { format in
                    Button {
                        export(format)
                    } label: {
                        Text(format.displayName)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
            }

            // Continue / restart
            HStack(spacing: 12) {
                Button("Keep Scanning") { viewModel.resumeScanning() }
                    .buttonStyle(.bordered)
                    .frame(maxWidth: .infinity)
                Button("New Scan") { viewModel.reset() }
                    .buttonStyle(.borderedProminent)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding()
        .background(Color(.systemBackground))
    }

    // MARK: Actions

    private func export(_ format: MeshExportFormat) {
        do {
            shareURL = try viewModel.exportCapturedMesh(as: format)
        } catch {
            exportError = error.localizedDescription
        }
    }
}

// Allow a bare URL to drive `.sheet(item:)`.
extension URL: Identifiable {
    public var id: String { absoluteString }
}
