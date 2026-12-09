# SPDX-License-Identifier: BSD-2-Clause
# Packs a minimal distribution of CEF into the package `chromium` of
# `ztk get` (beetlebugorg/ztk#1871): one folder for one target, with
# package.json, the library, the helper programs, the resources, the C
# headers, and the licenses, and its zip.
#
#   ztcl --allow file,channels,exec --tclsh tools/pack.tcl CEF_DIR TARGET VERSION OUT
#
# CEF_DIR is the folder of the unpacked archive cef_binary_..._minimal.
# TARGET is x86_64-linux, aarch64-linux, x86_64-macos, aarch64-macos, or
# x86_64-windows. VERSION is the version of the package, the version of
# CEF with no build part: 156.0.34. OUT gets OUT/TARGET/package.zip.
#
# On Linux the libraries lose their symbols (llvm-strip): libcef.so of
# CEF 156 goes from 1.48 GB to 278 MB. The files of macOS and Windows
# come with no symbols. The zip keeps no mode of a file, so package.json
# names the programs, and `ztk get` makes them executable.

if {[llength $argv] != 4} {
    puts stderr "usage: pack.tcl CEF_DIR TARGET VERSION OUT"
    exit 2
}
lassign $argv cef target version out
set targets {x86_64-linux aarch64-linux x86_64-macos aarch64-macos x86_64-windows}
if {$target ni $targets} {
    puts stderr "pack.tcl: no target \"$target\": $targets"
    exit 2
}

# The versions of CEF and of Chromium, from the first line of README.txt:
# "CEF Version: 156.0.34+g69a489b+chromium-156.0.8078.129".
set f [open [file join $cef README.txt]]
set readme [read $f]
close $f
if {![regexp {CEF Version:\s*(\S+)} $readme -> cefver]} {
    puts stderr "pack.tcl: no version of CEF in README.txt"
    exit 1
}
regexp {chromium-([0-9.]+)} $cefver -> chromium

set dir [file join $out $target pkg]
file delete -force $dir
file mkdir $dir

# The files of the library: Release/, and for Linux and Windows the
# files of Resources/ next to it, where libcef looks for them. On macOS
# the framework in Release/ holds its own resources.
foreach p [glob -directory [file join $cef Release] *] {
    file copy $p $dir
}
if {![string match *-macos $target]} {
    foreach p [glob -directory [file join $cef Resources] *] {
        file copy $p $dir
    }
}
file copy [file join $cef include] [file join $dir include]
file mkdir [file join $dir licenses]
foreach n {LICENSE.txt CREDITS.html} {
    if {[file exists [file join $cef $n]]} {
        file copy [file join $cef $n] [file join $dir licenses $n]
    }
}

# Linux: no symbols in the libraries.
if {[string match *-linux $target]} {
    foreach so [glob -nocomplain -directory $dir *.so *.so.*] {
        exec llvm-strip --strip-unneeded $so
    }
}

# The programs: the files with a mode for execution.
proc walk {root rel} {
    set out {}
    foreach p [lsort [glob -nocomplain -directory [file join $root $rel] *]] {
        set r [expr {$rel eq "" ? [file tail $p] : "$rel/[file tail $p]"}]
        if {[file isdirectory $p]} {
            lappend out {*}[walk $root $r]
        } elseif {[file executable $p] && ![string match *.dll $p] && ![string match *.so* $p]} {
            lappend out $r
        }
    }
    return $out
}
set progs [walk $dir ""]
if {[string match *-windows $target]} { set progs {} }

proc q {s} { return "\"[string map {\\ \\\\ \" \\\"} $s]\"" }
set json "\{\n"
append json "  \"name\": \"chromium\",\n  \"version\": [q $version],\n  \"abi\": 1,\n"
append json "  \"target\": [q $target],\n  \"cef\": [q $cefver],\n  \"chromium\": [q $chromium],\n"
append json "  \"executables\": \[[join [lmap p $progs {q $p}] {, }]\]\n\}\n"
set f [open [file join $dir package.json] w]
puts -nonewline $f $json
close $f

set zip [file join $out $target package.zip]
file delete -force $zip
exec sh -c {cd "$1" && zip -q -r -X -9 "$2" .} sh $dir [file normalize $zip]
puts "$target: [file size $zip] bytes in [file tail $zip], CEF $cefver"
