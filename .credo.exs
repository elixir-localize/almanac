# Credo configuration for Almanac, which follows Localize's policy: strict, with
# `Design.AliasUsage` disabled, because names such as `Localize.Calendar` and
# `Localize.Unit` read more clearly in full and some shadow the standard library
# when aliased. Every other finding is fixed and not ignored.
%{
  configs: [
    %{
      name: "default",
      strict: true,
      files: %{
        included: ["lib/", "mix/", "test/"]
      },
      checks: %{
        disabled: [
          {Credo.Check.Design.AliasUsage, []}
        ]
      }
    }
  ]
}
