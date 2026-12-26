using Test
using Markdown
using DocstringTranslationGoogleTransBackend: translate_with_googletrans

@testset "Translations preserve cached Markdown" begin
    original = Markdown.parse("""
    Hello `x`

    - Hello

    ```julia
    Hello
    ```
    """)
    original.meta[:path] = "doc.jl"
    before = string(original)
    function translate(code, text)
        replacement = Dict("ja" => "こんにちは", "fr" => "Bonjour")[code]
        return replace(text, "Hello" => replacement)
    end
    ja = translate_with_googletrans(original, :Japanese, translate)
    fr = translate_with_googletrans(original, "fr", translate)
    @test string(original) == before
    @test ja.meta[:path] == original.meta[:path]
    @test count("こんにちは", string(ja)) == 2
    @test count("Bonjour", string(fr)) == 2
    @test occursin("`x`", string(ja))
    @test occursin("Hello", string(ja))
    @test !occursin("こんにちは", string(fr))
end
