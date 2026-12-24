import Tests.Harness
import Tests.Cli
import Tests.Json
import Tests.Decode
import Tests.Schema
import Tests.Assets
import Tests.Check
import Tests.Digest
import Tests.Receipt
import Tests.Args
import Tests.CliStore
import Tests.Engine
import Tests.Evaluate
import Tests.Details
import Tests.Server
import Tests.Export
import Tests.Fields
import Tests.Replay
import Tests.Notices
import Tests.Snapshot
import Tests.Wasm
import Tests.Scale
import Tests.Differential

namespace Tests

/-- Suites that call no FFI code: the interpreter can run them (`TestPure.lean`, mutation
credit). -/
def pure : TestM Unit := do
  area "cli" do
    Tests.Cli.tests; Tests.Cli.skillTests; Tests.Cli.bindTests; Tests.Cli.readTests
    Tests.Cli.groupTests; Tests.Cli.exclusiveTests; Tests.Cli.workReadTests
  area "json" do Tests.Json.tests; Tests.Json.propertyTests; Tests.Json.diagnosticTests
  area "decode" do
    Tests.Decode.tests; Tests.Decode.sizeTests; Tests.Decode.outcomeOrderTests
    Tests.Decode.propertyTests; Tests.Differential.codecTests
  area "schema" Tests.Schema.tests
  area "assets" Tests.Assets.tests
  area "check" do
    Tests.Check.tests; Tests.Check.lintTableTests; Tests.Check.reuseTests
    Tests.Check.cycleProperty
  area "args" Tests.Args.tests
  area "engine" do
    Tests.Engine.tests; Tests.Engine.witnessTests; Tests.Engine.kindTests
    Tests.Engine.acceptanceTests
  area "evaluate" Tests.Evaluate.tests
  area "details" Tests.Details.tests
  area "server" Tests.Server.pureTests
  area "export" Tests.Export.pureTests
  area "fields" Tests.Fields.tests
  area "replay-pure" Tests.Replay.pureTests
  area "snapshot" do Tests.Snapshot.pureTests; Tests.Snapshot.stateTests
  area "wasm" do Tests.Wasm.pureTests; Tests.Wasm.markerTests; Tests.Wasm.writeTests

/-- Suites that call the C digest code, or run too long interpreted (plan-scale: 3 s, rerun by
every mutant): native binary alone (`lake test`). -/
def native : TestM Unit := do
  area "cli-help" Tests.Cli.helpTraceTests
  area "cli-write" Tests.Cli.writeTests
  area "digest" Tests.Digest.tests
  area "receipt" Tests.Receipt.tests
  area "cli-store" do
    Tests.CliStore.tests; Tests.CliStore.referenceTests; Tests.CliStore.cacheTests
    Tests.CliStore.linkTests; Tests.CliStore.ownFileTests; Tests.CliStore.recordTests
    Tests.CliStore.filesystemTests; Tests.CliStore.labelTests; Tests.CliStore.adviceTests
    Tests.CliStore.openerTests; Tests.CliStore.ownLinkTests; Tests.Cli.sizeCapTests
  area "server-native" do Tests.Server.nativeTests; Tests.Server.answerTests
  area "export-native" do
    Tests.Export.nativeTests; Tests.Export.bundleSizeTests; Tests.Export.rootedTests
  area "plan-scale" Tests.Engine.scaleTests
  area "check-scale" Tests.Scale.checkTests
  area "eval-scale" Tests.Scale.evalTests
  area "differential" Tests.Differential.tests
  area "json-scale" Tests.Json.scaleTests
  area "replay" Tests.Replay.tests
  Tests.Notices.tests
  area "fields-native" Tests.Fields.nativeTests
  area "snapshot-native" Tests.Snapshot.nativeTests
  area "wasm-native" Tests.Wasm.nativeTests

/-- Every suite, in run order (`lake test`). -/
def all : TestM Unit := do
  pure
  native

end Tests
