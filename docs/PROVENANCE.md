# Source and artwork provenance

The Git history originates at [nima-sa/YouTube-dislike-for-safari](https://github.com/nima-sa/YouTube-dislike-for-safari), through commit `3d5d3f234657881adfdac9257ba402c86be323b9`. Original commits and attribution are retained.

The estimate protocol follows the public documentation and source of the [estimate service](https://github.com/Anarios/return-youtube-dislike). This app is independent of that service and of any video website.

Current app images derive from a locally generated ginger fox on a mint background, selected on 2026-11-02. Until 2026.12.1 the fox held the estimate service's mark. Since 2026.12.2 that mark is replaced with an original drawing made for this project, and no third-party mark remains in the images. Toolbar images use the same drawing. Only the images actually packaged by the app are published; master files, prompts and unused variants remain local.

Release tooling is adapted from the maintainer's [Slowth](https://github.com/skar404/slowth) release tools: temporary signing keychains, provisioning validation, Apple processing checks, Developer ID notarization and separate publication. Model resources, app groups, blocking extensions and XcodeGen are omitted.

Historical upstream commits contain `xcuserdata` and the upstream developer's project settings. The current tree removes user data and hard-coded signing teams; history is retained rather than silently rewritten. Historical secret-pattern checks cover all reachable blobs. These checks are heuristic, not proof of absence. Any detected credential blocks push until revocation and reviewed history cleanup.

## License scope for new contributions

Denis Malin licenses his original contributions under MIT; see
[LICENSE.md](../LICENSE.md) and [COPYING](../COPYING).
