import SwiftUI

struct DictionaryView: View {
    @ObservedObject var viewModel: DictionaryViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color.boardBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Text("Dictionary")
                        .font(AppTheme.Font.title2)
                        .foregroundColor(Color.tileText)

                    Spacer()

                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(Color.tileText.opacity(0.5))
                            .font(.system(size: 20))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 12)

                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(Color.tileText.opacity(0.4))

                    TextField("Search for a word...", text: $viewModel.searchText)
                        .textFieldStyle(.roundedBorder)
                        .font(AppTheme.Font.body)
                        .onSubmit {
                            viewModel.search()
                        }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)

                if let isValid = viewModel.isValid {
                    HStack(spacing: 8) {
                        Image(systemName: isValid ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundColor(isValid ? Color.aiGreen : Color.tripleWordColor)
                        Text(isValid ? "Valid word" : "Not a valid word")
                            .font(AppTheme.Font.title3)
                            .foregroundColor(isValid ? Color.aiGreen : Color.tripleWordColor)
                    }
                    .cardStyle()
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }

                if viewModel.isSearching {
                    ProgressView()
                        .padding()
                } else if !viewModel.searchResults.isEmpty {
                    List(viewModel.searchResults.prefix(50), id: \.self) { word in
                        HStack {
                            Text(word)
                                .font(AppTheme.Font.body)
                                .foregroundColor(Color.tileText)

                            Spacer()

                            Circle()
                                .fill(Color.aiGreen)
                                .frame(width: 8, height: 8)
                        }
                        .listRowBackground(Color.tileBackground)
                    }
                    .listStyle(.plain)
                } else if viewModel.searchText.count >= 2 && viewModel.searchResults.isEmpty && viewModel.isValid != nil {
                    Text("No words found matching \"\(viewModel.searchText)\"")
                        .font(AppTheme.Font.body)
                        .foregroundColor(Color.tileText.opacity(0.5))
                        .padding()
                }

                Spacer()
            }
        }
        .frame(minWidth: 400, minHeight: 500)
        .onChange(of: viewModel.searchText) {
            viewModel.search()
        }
    }
}