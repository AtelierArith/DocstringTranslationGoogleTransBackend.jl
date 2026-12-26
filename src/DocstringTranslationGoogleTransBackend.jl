module DocstringTranslationGoogleTransBackend

using Base.Docs: DocStr
using Markdown: Markdown

include("LocalizedLiterals.jl")
using .LocalisedLiterals: LocalisedLiterals, ALL_LANGUAGES_DICT

const DEFAULT_LANG = Ref{String}("en")

export @switchlang!, @revertlang!

function tocode(s)
    m = match(r"```\s*(.*?)\s*```", s)
    isnothing(m) && return s
    Markdown.Code("", replace(s, r"```\s*(.*?)\s*```"m => s"\1"))
end

preprocess(c) = c
preprocess(c::Markdown.LaTeX) = c
preprocess(c::Markdown.Code) = "```" * c.code * "```"
function preprocess(c::Markdown.Link)
    map(c.text) do t
        preprocess(t)
    end |> join
end
translate!(c, translate_text) = c
function translate!(md::Markdown.MD, translate_text)
    for c in md.content
        translate!(c, translate_text)
    end
    md
end
function translate!(p::Markdown.Paragraph, translate_text)
    pnew = map(p.content) do c
        preprocess(c)
    end

    t = join(pnew)
    t = translate_text(t)
    # for instance "```x```" => "\n```x```\n"
    ts = split(replace(t, r"```\s*(.*?)\s*```"m => s"\n```\1```\n"), "\n")
    ts = filter(ts) do t
        !isempty(t)
    end
    p.content = Markdown.Paragraph(tocode.(ts)).content
end

function translate!(li::Markdown.List, translate_text)
    for iter in li.items
        for i in iter
            translate!(i, translate_text)
        end
    end
end


function translate_with_googletrans(md::Markdown.MD, lang, translator = LocalisedLiterals.translate)
    name = String(lang)
    code = haskey(ALL_LANGUAGES_DICT, name) ? only(ALL_LANGUAGES_DICT[name]) : name
    # Docs caches the original Markdown. Translate only a private copy of
    # its contents so reverting or switching languages keeps the source.
    result = Markdown.MD(deepcopy(md.content), copy(md.meta))
    translate!(result, text -> translator(code, text))
end

function switchlang!(lang::Union{String,Symbol})
    DEFAULT_LANG[] = only(ALL_LANGUAGES_DICT[String(lang)])
end

function switchlang!(node::QuoteNode)
    lang = node.value
    switchlang!(lang)
end

function default_lang()
    return DEFAULT_LANG[]
end

"""
	@switchlang!(lang)

Modify Docs.parsedoc(d::DocStr) to insert translation engine.
"""
macro switchlang!(lang)
    switchlang!(lang)
    @eval function Docs.parsedoc(d::DocStr)
        if d.object === nothing
            md = Docs.formatdoc(d)
            md.meta[:module] = d.data[:module]
            md.meta[:path] = d.data[:path]
            d.object = md
        end
        translate_with_googletrans(d.object, string($(lang)))
    end
end

"""
	@revertlang!

re-evaluate original implementation for 
Docs.parsedoc(d::DocStr)
"""
macro revertlang!()
    switchlang!("English")
    @eval function Docs.parsedoc(d::DocStr)
        if d.object === nothing
            md = Docs.formatdoc(d)
            md.meta[:module] = d.data[:module]
            md.meta[:path] = d.data[:path]
            d.object = md
        end
        d.object
    end
end

function __init__()
    #PythonCall.pycopy!(Translator, pyimport("googletrans").Translator)
end

end # module DocstringTranslationGoogleTransBackend
