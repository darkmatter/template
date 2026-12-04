# Renderers for the files declared under nix/files/. They are plain functions
# evaluated by Nix (no builds), so `nix eval` shows exactly the text that
# `x files` writes and `nix flake check` compares against.
#
# Keys come out in Nix attribute order (sorted). Formats that allow comments
# start with a banner naming the Nix source to edit.
{lib}: let
  inherit (builtins) attrNames concatStringsSep elem isAttrs isBool isList isNull isString match toJSON;

  banner = source: ''
    # Generated from ${source} by `x files` (nix run .#write-files).
    # Edit that file instead: `nix flake check` fails when this one drifts.
  '';

  # JSON with two-space indentation and one member per line.
  jsonValue = indent: v: let
    inner = indent + "  ";
    member = k: inner + toJSON k + ": " + jsonValue inner v.${k};
  in
    if isAttrs v && v != {}
    then "{\n" + concatStringsSep ",\n" (map member (attrNames v)) + "\n" + indent + "}"
    else if isList v && v != []
    then "[\n" + concatStringsSep ",\n" (map (x: inner + jsonValue inner x) v) + "\n" + indent + "]"
    else toJSON v;

  # YAML subset: mappings, sequences, and scalars. Strings stay plain only
  # when no YAML 1.1 or 1.2 reader could take them for anything else;
  # everything else is double-quoted with JSON escaping, which YAML accepts.
  ambiguous = ["" "~" "null" "true" "false" "yes" "no" "on" "off" "y" "n" ".inf" ".nan"];
  isPlain = s:
    match "[A-Za-z_./][A-Za-z0-9_./@+ -]*" s
    != null
    && match ".* " s == null
    && !(elem (lib.toLower s) ambiguous);

  isBlock = v: isString v && lib.hasInfix "\n" v && !(lib.hasSuffix "\n\n" v) && match "[ \t].*" v == null;

  scalar = v:
    if isNull v
    then "null"
    else if isBool v
    then lib.boolToString v
    else if isString v && isPlain v
    then v
    else toJSON v;

  # A literal block scalar. `|` keeps one final newline; `|-` keeps none.
  block = indent: s: let
    chomp =
      if lib.hasSuffix "\n" s
      then ""
      else "-";
    body = lib.splitString "\n" (lib.removeSuffix "\n" s);
  in
    "|${chomp}\n" + concatStringsSep "\n" (map (l: lib.optionalString (l != "") (indent + l)) body);

  isNested = v: (isAttrs v && v != {}) || (isList v && v != []);

  entry = indent: head: v:
    if isBlock v
    then ["${indent}${head} ${block (indent + "  ") v}"]
    else if isNested v
    then ["${indent}${head}"] ++ yamlLines (indent + "  ") v
    else ["${indent}${head} ${scalar v}"];

  item = indent: v:
    if isAttrs v && v != {}
    then let
      nested = yamlLines (indent + "  ") v;
    in
      ["${indent}- ${lib.removePrefix "${indent}  " (lib.head nested)}"] ++ lib.tail nested
    else entry indent "-" v;

  yamlLines = indent: v:
    if isAttrs v
    then lib.concatMap (k: entry indent "${scalar k}:" v.${k}) (attrNames v)
    else lib.concatMap (item indent) v;
in {
  inherit banner;

  json = v: jsonValue "" v + "\n";

  yaml = {
    source,
    value,
  }:
    banner source + concatStringsSep "\n" (yamlLines "" value) + "\n";

  lines = {
    source,
    lines,
  }:
    banner source + concatStringsSep "\n" lines + "\n";
}
