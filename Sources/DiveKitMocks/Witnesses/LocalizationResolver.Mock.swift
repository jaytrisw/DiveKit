import DiveKit
import DiveKitLocalization
import Foundation

public extension LocalizationResolver {
    /// A mock of a localization resolver that records its calls.
    ///
    /// Pass ``resolver`` wherever DiveKit takes a `LocalizationResolver`.
    ///
    /// ```swift
    /// let mock = LocalizationResolver.Mock()
    ///
    /// given(mock).resolve().willReturn("30.000 fathoms")
    ///
    /// Localization.standard.withResolver(mock.resolver) {
    ///     label.text = depth.formatted(.depth(.feet, style: .short))
    /// }
    /// ```
    ///
    /// A call that matches none of the given results fails the test, and returns
    /// what the original resolver returns. Use ``Mock/Unstubbed/calculates`` to
    /// allow such calls.
    ///
    /// - Since: 1.0.0
    final class Mock: Mocking {
        /// The resolver to pass to DiveKit.
        ///
        /// - Since: 1.0.0
        public let resolver: LocalizationResolver

        private let recorder: DiveKitMocks.Mock.Recorder

        /// Creates a mock.
        ///
        /// - Parameters:
        ///   - original: The resolver used for calls with no given result.
        ///   - unstubbed: What the mock does when a call has no given result.
        /// - Since: 1.0.0
        public init(_ original: LocalizationResolver = .default, unstubbed: DiveKitMocks.Mock.Unstubbed = .fails) {
            let recorder = DiveKitMocks.Mock.Recorder(unstubbed: unstubbed)
            self.recorder = recorder
            resolver = .init { key, arguments, locale in
                recorder.record(
                    Input(key: key.key, arguments: arguments.compactMap { $0 as? Double }, locale: locale),
                    function: "resolve(key:arguments:locale:)") {
                        original.resolve(key, arguments, locale)
                    }
            }
        }
    }
}

public extension LocalizationResolver.Mock {
    /// The arguments of `resolve`.
    ///
    /// - Since: 1.0.0
    struct Input: Sendable {
        /// The localization key.
        ///
        /// - Since: 1.0.0
        public let key: String

        /// The format arguments. Arguments that are not `Double` values are
        /// left out.
        ///
        /// - Since: 1.0.0
        public let arguments: [Double]

        /// The locale.
        ///
        /// - Since: 1.0.0
        public let locale: Locale
    }

    /// The members of the mock, to give results to or to verify.
    ///
    /// - Since: 1.0.0
    struct Members<Phase>: Sendable {
        let recorder: DiveKitMocks.Mock.Recorder
    }

    /// The members that can be given a result. Prefer ``given(_:)``.
    ///
    /// - Since: 1.0.0
    var stubs: Members<DiveKitMocks.Mock.Stubbing> {
        .init(recorder: recorder)
    }

    /// The members whose calls can be verified. Prefer ``verify(_:)``.
    ///
    /// - Since: 1.0.0
    var verification: Members<DiveKitMocks.Mock.Verifying> {
        .init(recorder: recorder)
    }
}

public extension LocalizationResolver.Mock.Members {
    /// Returns the member that matches calls of `resolve`.
    ///
    /// - Parameters:
    ///   - key: A condition on the localization key.
    ///   - arguments: A condition on the format arguments. DiveKit passes
    ///     `Double` values, and arguments of other types are not recorded.
    ///   - locale: A condition on the locale.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func resolve(
        key: DiveKitMocks.Mock.Parameter<String> = .any,
        arguments: DiveKitMocks.Mock.Parameter<[Double]> = .any,
        locale: DiveKitMocks.Mock.Parameter<Locale> = .any) -> DiveKitMocks.Mock.Member<Phase, Self, LocalizationResolver.Mock.Input, String, Never> {
            .init(members: self, recorder: recorder, function: #function) {
                key.matches($0.key) && arguments.matches($0.arguments) && locale.matches($0.locale)
            }
        }
}

private extension String.LocalizationValue {
    /// The key itself. The type doesn't expose it, but looking it up in a table
    /// that doesn't exist does.
    var key: String {
        .init(localized: self, table: "DiveKitMocks.missing", bundle: .main)
    }
}
