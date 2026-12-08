#!/bin/sh
# walkthrough-copy.sh - a fresh copy for one walkthrough group (DESIGN Walkthroughs,
# T-252, the standard's rule 38): its own HOME with this configuration linked in as
# README step 3 does, and a small CMake project with git history, so a walk never
# touches the owner's files, history or caches.
#
#   sh scripts/walkthrough-copy.sh W-n [DIR]
#
# DIR must not exist or be empty, and lie outside this repository; without it
# ~/walk-W-n, under the same rules (D-273: no folder reaches HOME through a link, so
# CMake, clangd and Emacs spell the copy one way).  The copy holds:
#   home/.emacs.d/   init.el and early-init.el linked to this repository; custom.el
#                    with the patched clangd when /opt/clangd-index-nav has it
#   project/         "shapes": CMakePresets.json (debug, release), include/ and src/
#                    (rectangle.h is implemented in rect_impl.cc), tests (one fails),
#                    a program taking --scale, a Python file with cells, notes.md;
#                    git branches main, feature and clash (clash conflicts with main)
#   start.sh         the walk's Emacs: HOME=home, its own server name walk-W-n
# Every group but W-3 gets the debug preset configured (W-3's walk configures it).
# Ends by naming the directory and its size.  Deletes nothing.
set -eu

usage() {
    echo "usage: sh scripts/walkthrough-copy.sh W-n [DIR]" >&2
    exit 2
}
[ $# -ge 1 ] && [ $# -le 2 ] || usage
group=$1
case $group in
    W-[1-9]|W-[1-9][0-9]) ;;
    *) usage ;;
esac
repo=$(cd "$(dirname "$0")/.." && pwd -P)
for tool in git; do
    command -v "$tool" >/dev/null 2>&1 || { echo "walkthrough-copy: $tool not found" >&2; exit 1; }
done

inside() {
    echo "walkthrough-copy: $1 is inside the repository $repo" >&2
    exit 1
}
if [ $# -eq 2 ]; then
    dir=$2
    case $dir in
        /*) ;;
        *) dir=$(pwd -P)/$dir ;;
    esac
else
    [ -n "${HOME:-}" ] || { echo "walkthrough-copy: HOME is not set" >&2; exit 1; }
    dir=${HOME%/}/walk-$group
fi
case $dir/ in
    "$repo"/*) inside "$dir" ;;
esac
if [ -e "$dir" ] && [ -n "$(ls -A "$dir")" ]; then
    echo "walkthrough-copy: $dir is not empty; name a new directory or move it aside" >&2
    exit 1
fi
mkdir -p "$dir"
dir=$(cd "$dir" && pwd -P)
case $dir/ in
    "$repo"/*) inside "$dir (through a link)" ;;
esac
# One spelling for CMake, clangd and Emacs: on macOS CMake writes /private/tmp and
# /private/var as /tmp and /var (D-266), so the copy is named the way the build names it.
if [ "$(uname)" = Darwin ]; then
    case $dir in
        /private/tmp/*|/private/var/*) dir=${dir#/private} ;;
    esac
fi

# --- the configuration, as README step 3 links it -------------------------------------
mkdir -p "$dir/home/.emacs.d"
ln -s "$repo/init.el" "$dir/home/.emacs.d/init.el"
ln -s "$repo/early-init.el" "$dir/home/.emacs.d/early-init.el"
if [ -x /opt/clangd-index-nav/bin/clangd ]; then
    cat > "$dir/home/.emacs.d/custom.el" <<'EOF'
;;; custom.el --- a walkthrough copy's settings  -*- lexical-binding: t; -*-
;; The setting README asks for when the patched clangd is installed.  The cookie above
;; keeps Emacs 31 from warning at startup about a file without it (T-259).
(custom-set-variables
 '(emacs-cpp-clangd-program "/opt/clangd-index-nav/bin/clangd"))
EOF
fi

# --- the project ------------------------------------------------------------------------
p=$dir/project
mkdir -p "$p/include/shapes" "$p/src" "$p/tests" "$p/python"

cat > "$p/CMakeLists.txt" <<'EOF'
cmake_minimum_required(VERSION 3.21)
project(shapes CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

add_library(shapes src/circle.cc src/rect_impl.cc src/total.cc)
target_include_directories(shapes PUBLIC include)

add_executable(shapes-demo src/main.cc)
target_link_libraries(shapes-demo PRIVATE shapes)

enable_testing()
add_executable(test_area tests/test_area.cc)
target_link_libraries(test_area PRIVATE shapes)
add_test(NAME area COMMAND test_area)
add_executable(test_perimeter tests/test_perimeter.cc)
target_link_libraries(test_perimeter PRIVATE shapes)
add_test(NAME perimeter COMMAND test_perimeter)
EOF

cat > "$p/CMakePresets.json" <<'EOF'
{
  "version": 3,
  "configurePresets": [
    {
      "name": "debug",
      "generator": "Ninja",
      "binaryDir": "${sourceDir}/build/debug",
      "cacheVariables": {
        "CMAKE_BUILD_TYPE": "Debug",
        "CMAKE_EXPORT_COMPILE_COMMANDS": "ON",
        "CMAKE_CXX_EXTENSIONS": "OFF"
      }
    },
    {
      "name": "release",
      "generator": "Ninja",
      "binaryDir": "${sourceDir}/build/release",
      "cacheVariables": {
        "CMAKE_BUILD_TYPE": "Release",
        "CMAKE_EXPORT_COMPILE_COMMANDS": "ON",
        "CMAKE_CXX_EXTENSIONS": "OFF"
      }
    }
  ],
  "buildPresets": [
    { "name": "debug", "configurePreset": "debug" },
    { "name": "release", "configurePreset": "release" }
  ],
  "testPresets": [
    { "name": "debug", "configurePreset": "debug", "output": { "outputOnFailure": true } }
  ]
}
EOF

cat > "$p/.gitignore" <<'EOF'
build/
.cache/
notes.pdf
notes.html
EOF

cat > "$p/.clang-format" <<'EOF'
BasedOnStyle: LLVM
IndentWidth: 4
EOF

cat > "$p/.clang-tidy" <<'EOF'
Checks: '-*,modernize-use-nullptr,readability-braces-around-statements'
EOF

cat > "$p/.dir-locals.el" <<'EOF'
((c++-ts-mode . ((c-ts-indent-offset . 4)
                 (indent-tabs-mode . nil))))
EOF

cat > "$p/include/shapes/shape.h" <<'EOF'
#pragma once

#include <string>

namespace geo {

/// A plane figure.
class Shape {
  public:
    virtual ~Shape() = default;
    virtual double area() const = 0;
    virtual double perimeter() const = 0;
    virtual std::string name() const = 0;
};

} // namespace geo
EOF

cat > "$p/include/shapes/circle.h" <<'EOF'
#pragma once

#include "shapes/shape.h"

namespace geo {

class Circle : public Shape {
  public:
    explicit Circle(double radius);
    double area() const override;
    double perimeter() const override;
    std::string name() const override;
    double radius() const { return radius_; }

  private:
    double radius_;
};

} // namespace geo
EOF

cat > "$p/include/shapes/rectangle.h" <<'EOF'
#pragma once

#include "shapes/shape.h"

namespace geo {

/// Implemented in src/rect_impl.cc.
class Rectangle : public Shape {
  public:
    Rectangle(double width, double height);
    double area() const override;
    double perimeter() const override;
    std::string name() const override;

  private:
    double width_;
    double height_;
};

} // namespace geo
EOF

cat > "$p/include/shapes/total.h" <<'EOF'
#pragma once

#include <memory>
#include <vector>

#include "shapes/shape.h"

namespace geo::util {

double scaled(double value, double scale);
double total_area(const std::vector<std::unique_ptr<Shape>> &shapes, double scale);

} // namespace geo::util
EOF

cat > "$p/src/circle.cc" <<'EOF'
#include "shapes/circle.h"

namespace geo {

namespace {
constexpr double pi = 3.14159265358979323846;
}

Circle::Circle(double radius) : radius_(radius) {}

double Circle::area() const { return pi * radius_ * radius_; }

double Circle::perimeter() const { return 2.0 * pi * radius_; }

std::string Circle::name() const { return "circle"; }

} // namespace geo
EOF

cat > "$p/src/rect_impl.cc" <<'EOF'
#include "shapes/rectangle.h"

namespace geo {

Rectangle::Rectangle(double width, double height) : width_(width), height_(height) {}

double Rectangle::area() const { return width_ * height_; }

double Rectangle::perimeter() const { return 2.0 * (width_ + height_); }

std::string Rectangle::name() const { return "rectangle"; }

} // namespace geo
EOF

cat > "$p/src/total.cc" <<'EOF'
#include "shapes/total.h"

namespace geo::util {

double scaled(double value, double scale) { return value * scale; }

double total_area(const std::vector<std::unique_ptr<Shape>> &shapes, double scale) {
    if (shapes.empty())
        return 0.0;
    double sum = 0.0;
    for (const auto &shape : shapes) {
        sum += scaled(shape->area(), scale);
    }
    return sum;
}

} // namespace geo::util
EOF

cat > "$p/src/main.cc" <<'EOF'
#include <cstdlib>
#include <cstring>
#include <iostream>
#include <memory>
#include <vector>

#include "shapes/circle.h"
#include "shapes/rectangle.h"
#include "shapes/total.h"

int main(int argc, char **argv) {
    if (argc < 1 || argv[0] == NULL) {
        return 1;
    }
    double scale = 1.0;
    for (int i = 1; i + 1 < argc; ++i) {
        if (std::strcmp(argv[i], "--scale") == 0) {
            scale = std::atof(argv[i + 1]);
        }
    }
    std::vector<std::unique_ptr<geo::Shape>> shapes;
    shapes.push_back(std::make_unique<geo::Circle>(1.0));
    shapes.push_back(std::make_unique<geo::Rectangle>(2.0, 3.0));
    for (const auto &shape : shapes) {
        std::cout << shape->name() << ": " << shape->area() << "\n";
    }
    const double total = geo::util::total_area(shapes, scale);
    std::cout << "total: " << total << "\n";
    return 0;
}
EOF

cat > "$p/tests/check.h" <<'EOF'
#pragma once

#include <cmath>
#include <iostream>

inline int failures = 0;

inline void check_near(const char *what, double got, double want) {
    if (std::fabs(got - want) > 1e-9) {
        std::cout << "FAIL " << what << ": got " << got << ", want " << want << "\n";
        ++failures;
    } else {
        std::cout << "PASS " << what << "\n";
    }
}
EOF

cat > "$p/tests/test_area.cc" <<'EOF'
#include "check.h"
#include "shapes/circle.h"
#include "shapes/rectangle.h"

int main() {
    check_near("circle area", geo::Circle(1.0).area(), 3.14159265358979323846);
    check_near("rectangle area", geo::Rectangle(2.0, 3.0).area(), 6.0);
    return failures == 0 ? 0 : 1;
}
EOF

cat > "$p/tests/test_perimeter.cc" <<'EOF'
#include "check.h"
#include "shapes/rectangle.h"

int main() {
    // Wrong on purpose: the walk fixes it (2 * (2 + 3) is 10).
    check_near("rectangle perimeter", geo::Rectangle(2.0, 3.0).perimeter(), 12.0);
    return failures == 0 ? 0 : 1;
}
EOF

cat > "$p/python/analysis.py" <<'EOF'
# %% the data
import math
import statistics

radii = [1.0, 2.0, 3.5]
areas = [math.pi * r * r for r in radii]


def largest(values):
    return max(values)


# %% summary
print("mean area:", statistics.mean(areas))
print("largest:", largest(areas))
EOF

cat > "$p/notes.md" <<'EOF'
# Shapes notes

The area of a circle is $A = \pi r^2$; a rectangle's is $w h$.

$$P = 2 (w + h)$$

- `Circle` lives in `include/shapes/circle.h`.
- `Rectangle` is implemented in `src/rect_impl.cc`.
EOF

# --- git history: main, feature (no conflict), clash (conflicts with main) -------------
g() { git -C "$p" "$@"; }
g init -q -b main
g config user.name "Walkthrough"
g config user.email "walkthrough@example.invalid"
g add -A
g commit -q -m "shapes: circle, rectangle, totals"
g branch clash
g checkout -q -b feature
sed 's|double radius() const { return radius_; }|double radius() const { return radius_; }\
    double diameter() const { return 2.0 * radius_; }|' \
    "$p/include/shapes/circle.h" > "$p/circle.h.new"
mv "$p/circle.h.new" "$p/include/shapes/circle.h"
sed 's|return "circle";|return "circle (feature branch)";|' "$p/src/circle.cc" > "$p/circle.cc.new"
mv "$p/circle.cc.new" "$p/src/circle.cc"
sed 's|return "rectangle";|return "rectangle (feature branch)";|' "$p/src/rect_impl.cc" > "$p/rect.cc.new"
mv "$p/rect.cc.new" "$p/src/rect_impl.cc"
g commit -q -am "circle: diameter; names name the branch"
g checkout -q clash
sed 's|"total: "|"sum of areas: "|' "$p/src/main.cc" > "$p/main.cc.new"
mv "$p/main.cc.new" "$p/src/main.cc"
g commit -q -am "main: say sum of areas"
g checkout -q main
sed 's|"total: "|"total area: "|' "$p/src/main.cc" > "$p/main.cc.new"
mv "$p/main.cc.new" "$p/src/main.cc"
g commit -q -am "main: say total area"

# --- the walk's Emacs -------------------------------------------------------------------
cat > "$dir/start.sh" <<EOF
#!/bin/sh
# Start the $group walk's Emacs: HOME is this copy's, the server is walk-$group.
here='$dir'
emacs=\${EMACS:-}
if [ -z "\$emacs" ]; then
    if [ -x /Applications/MacPorts/Emacs.app/Contents/MacOS/Emacs ]; then
        emacs=/Applications/MacPorts/Emacs.app/Contents/MacOS/Emacs
    else
        emacs=emacs
    fi
fi
HOME="\$here/home" exec "\$emacs" --chdir="\$here/project" \\
    --eval '(progn (require (quote server)) (setq server-name "walk-$group") (server-start))' \\
    "\$here/project/src/main.cc" </dev/null
EOF
chmod +x "$dir/start.sh"

# --- configure (the W-3 walk does it itself) ------------------------------------------
if [ "$group" != W-3 ]; then
    if command -v cmake >/dev/null 2>&1; then
        (cd "$p" && cmake --preset debug >"$dir/configure.log" 2>&1) || {
            echo "walkthrough-copy: cmake --preset debug failed; see $dir/configure.log" >&2
            exit 1
        }
    else
        echo "walkthrough-copy: cmake not found; the project is not configured" >&2
        exit 1
    fi
fi

echo "walkthrough-copy: $group in $dir ($(du -sk "$dir" | cut -f1) KB)"
echo "walkthrough-copy: start its Emacs with: sh $dir/start.sh"
