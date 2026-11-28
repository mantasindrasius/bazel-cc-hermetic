"""An analysis test: cc_target_binary with an unknown target name fails, naming the target."""

load("@bazel_skylib//lib:unittest.bzl", "analysistest", "asserts")

def _unknown_target_test_impl(ctx):
    env = analysistest.begin(ctx)
    asserts.expect_failure(env, "no_such_target")
    return analysistest.end(env)

unknown_target_test = analysistest.make(_unknown_target_test_impl, expect_failure = True)
