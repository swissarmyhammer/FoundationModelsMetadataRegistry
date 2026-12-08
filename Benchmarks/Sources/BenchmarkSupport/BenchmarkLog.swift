import Foundation

/// Prints `line` at once, so that a person sees the progress of a long run.
/// A benchmark is a command-line tool, and its standard output is its report.
///
/// - Parameter line: the line.
public func log(_ line: String) {
  // swiftlint:disable:next no_direct_standard_out_logs
  print(line)  // The standard output of a benchmark is its report.
  fflush(stdout)
}

/// The count of load averages that `getloadavg` gives: 1, 5 and 15 minutes.
private let loadAverageCount = 3

/// The load average of the machine for 1, 5 and 15 minutes, or no value when
/// the system gives none.
public func loadAverage() -> [Double] {
  var loads = [Double](repeating: 0, count: loadAverageCount)
  let count = getloadavg(&loads, Int32(loads.count))
  return count == loads.count ? loads : []
}
