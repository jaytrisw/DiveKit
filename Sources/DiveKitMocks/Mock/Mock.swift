/// A namespace for the types that stub and verify mocks.
///
/// - Since: 1.0.0
public enum Mock {}

public extension Mock {
    /// The phase of a mock member that is being given a result.
    ///
    /// - Since: 1.0.0
    enum Stubbing {}

    /// The phase of a mock member whose calls are being verified.
    ///
    /// - Since: 1.0.0
    enum Verifying {}
}
