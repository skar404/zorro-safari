import Foundation
@main struct Tests {
 static func main() async throws {
  for text in ["https://youtu.be/BoPiM57aJSc?t=9", "Video https://www.youtube.com/watch?v=BoPiM57aJSc&t=9", "https://m.youtube.com/shorts/BoPiM57aJSc", "https://youtube.com/live/BoPiM57aJSc"] { assert(SharedVideo.id(in: text) == "BoPiM57aJSc") }
  for text in ["https://youtube.com.evil.org/watch?v=BoPiM57aJSc", "https://youtube.com/watch?v=bad", "https://youtube.com/watch?v=BoPiM57aJSc&v=AAAAAAAAAAA", "https://youtu.be/BoPiM57aJSc https://youtu.be/AAAAAAAAAAA", "file:///watch?v=BoPiM57aJSc"] { assert(SharedVideo.id(in: text) == nil) }
  let decoder = JSONDecoder()
  let zero = try decoder.decode(VideoStatistics.self, from: Data("{\"likes\":0,\"dislikes\":0}".utf8)).validated(for: "BoPiM57aJSc")
  assert(zero.dislikes == 0)
  for json in ["{\"likes\":1,\"dislikes\":-1}", "{\"likes\":1,\"dislikes\":1.2}", "{\"likes\":1,\"dislikes\":null}", "{\"id\":\"wrong\",\"likes\":1,\"dislikes\":1}"] {
   do { _ = try decoder.decode(VideoStatistics.self, from: Data(json.utf8)).validated(for: "BoPiM57aJSc"); fatalError("accepted invalid data") } catch {}
  }
  let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  defer { try? FileManager.default.removeItem(at: folder) }
  let permission = EstimatePermission(folder: folder)
  // An invalid ID never reaches the network, so its error shows which check comes first.
  func outcome() async -> StatisticsError? {
   do { _ = try await StatisticsClient.fetch(videoID: "bad", permission: permission); return nil } catch { return error as? StatisticsError }
  }
  assert(!permission.isAllowed)
  var result = await outcome(); assert(result == .permissionRequired)
  try permission.set(false); result = await outcome(); assert(result == .permissionRequired)
  try permission.set(true); assert(EstimatePermission(folder: folder).isAllowed); result = await outcome(); assert(result == .invalidResponse)
  try permission.set(false); result = await outcome(); assert(result == .permissionRequired)
  print("Share permission checks passed")
  print("14 share parser/response checks passed")
 }
}
