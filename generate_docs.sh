#!/bin/bash
################################################################################
# Lumen Documentation Generator (FORD)
#
# This script generates comprehensive FORD documentation for the Lumen code
# with modern design, mathematical formulas, and professional dark theme.
#
# Usage: ./generate_docs.sh [options]
#
# Options:
#   -h, --help       Show this help message
#   -o, --open       Open documentation in browser after generation
#   -c, --clean      Clean previous documentation before generating
#   -v, --verbose    Verbose output
#   -s, --serve      Serve documentation locally after generation
#   -V, --version X  Documentation version (default: "version:" of .ford)
#   -g, --general    Also regenerate the general documentation (default: only for the newest release)
#   -G, --no-general Do not regenerate the general documentation
#
# The documentation of each release is generated in its own folder,
# doc/ford_output/<version>/ , and listed in doc/ford_output/versions.json.
################################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Default options
OPEN_BROWSER=false
CLEAN_FIRST=false
VERBOSE=false
SERVE_DOCS=false
DOC_VERSION=""
GENERAL_MODE="auto"

# Get script directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SCRIPT_DIR"

################################################################################
# Functions
################################################################################

print_header() {
    echo -e "${BLUE}╔════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║${NC}  🌊 Lumen Documentation Generator (FORD)                       ${BLUE}║${NC}"
    echo -e "${BLUE}╚════════════════════════════════════════════════════════════════╝${NC}"
    echo ""
}

print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

show_help() {
    cat << EOF
Lumen Documentation Generator (FORD)

Usage: ./generate_docs.sh [options]

Options:
  -h, --help       Show this help message
  -o, --open       Open documentation in browser after generation
  -c, --clean      Clean previous documentation before generating
  -v, --verbose    Verbose output (show all FORD messages)
  -s, --serve      Serve documentation locally on http://localhost:8000
  -V, --version X  Version of the documentation, e.g. 3.0 or dev
                   (default: the "version:" entry of the .ford file)
  -g, --general    Also regenerate the general documentation (default: only when
                   the version is the newest release)
  -G, --no-general Do not regenerate the general documentation

The documentation of each release is written to doc/ford_output/<version>/.
The general (version independent) documentation is written to doc/ford_output/general/.
Folders of other versions are kept, and doc/ford_output/versions.json and
doc/ford_output/index.html are updated (the latest numbered version is the default).
To publish, copy the whole doc/ford_output/ folder on the web server (do not delete
the other versions there).

Examples:
  ./generate_docs.sh                    # Generate documentation
  ./generate_docs.sh -o                 # Generate and open in browser
  ./generate_docs.sh -c -v              # Clean and generate with verbose output
  ./generate_docs.sh -s                 # Generate and serve locally
  ./generate_docs.sh -V 2.3             # Generate the documentation of release 2.3

EOF
}

check_dependencies() {
    print_info "Checking dependencies..."
    
    # Check for Python 3
    if ! command -v python3 &> /dev/null; then
        print_error "Python 3 is not installed!"
        echo "Please install Python 3.7 or higher"
        exit 1
    fi
    
    PYTHON_VERSION=$(python3 --version 2>&1 | awk '{print $2}')
    print_success "Python 3 found (version $PYTHON_VERSION)"
    
    # Check for ford
    if ! python3 -m pip show FORD &> /dev/null; then
        print_error "FORD is not installed!"
        echo "Please install FORD:"
        echo "  pip install FORD"
        echo ""
        echo "Or install from requirements:"
        echo "  pip install -r doc/requirements.txt"
        exit 1
    fi
    
    FORD_VERSION=$(python3 -c "import ford; print(ford.__version__)" 2>/dev/null || echo "unknown")
    print_success "FORD found (version $FORD_VERSION)"
    
    # Check for graphviz
    if ! command -v dot &> /dev/null; then
        print_warning "Graphviz (dot) is not installed - graphs will not be generated"
        echo "  macOS:   brew install graphviz"
        echo "  Ubuntu:  sudo apt-get install graphviz"
    else
        DOT_VERSION=$(dot -V 2>&1 | head -n1)
        print_success "Graphviz found ($DOT_VERSION)"
    fi
    
    echo ""
}

clean_documentation() {
    print_info "Cleaning previous documentation..."
    
    if [ -d "$OUTPUT_DIR" ]; then
        rm -rf "$OUTPUT_DIR"
        print_success "Removed $OUTPUT_DIR/"
    fi
    
    echo ""
}

# Build one FORD site: run_ford <release|general> <output folder>
# release: the documentation of one release (code + release pages)   -> doc/ford_output/<version>/
# general: the version independent pages (no source code)             -> doc/ford_output/general/
run_ford() {
    local site="$1" out="$2"
    local pages_dir=".ford.pages.$site" config=".ford.build.$site"
    local general_root release_root
    python3 doc/ford/assemble_pages.py "$site" "$DOC_VERSION" doc/markdown "$pages_dir" || return 1

    if [ "$site" = "release" ]; then
        general_root="../general/"; release_root=""
        sed -e "s|^version:.*|version: $DOC_VERSION|" \
            -e "s|^output_dir:.*|output_dir: ./$out|" \
            -e "s|^page_dir:.*|page_dir: ./$pages_dir|" .ford > "$config"
    else
        general_root=""; release_root="../$DOC_VERSION/"
        # no source code in the general site: src_dir is a folder with a placeholder file (FORD needs one source file)
        mkdir -p ".ford.empty_src"
        printf 'module general_docs_placeholder\n  !! Placeholder: the general documentation has no source code.\nend module general_docs_placeholder\n' > .ford.empty_src/placeholder.f90
        awk '/^src_dir:/ {print "src_dir: ./.ford.empty_src"; skip=1; next}
             skip && /^[ \t]/ {next}
             {skip=0; print}' .ford | \
        sed -e "s|^version:.*|version: $DOC_VERSION|" \
            -e "s|^output_dir:.*|output_dir: ./$out|" \
            -e "s|^page_dir:.*|page_dir: ./$pages_dir|" \
            -e "/^exclude:/,/^macro:/{/^macro:/!d}" > "$config"
    fi
    sed -i -e "s|@GENERAL@|$general_root|g" -e "s|@RELEASE@|$release_root|g" "$config"

    if ! ford "$config"; then
        rm -rf "$config" "$pages_dir" .ford.empty_src
        print_error "FORD failed ($site)"
        return 1
    fi
    rm -rf "$config" "$pages_dir" .ford.empty_src

    print_info "Adding custom navigation menu ($site)..."
    python3 doc/ford/add_nav_menu.py "$out" "$DOC_VERSION" "$site"
}

generate_documentation() {
    print_info "Generating documentation with FORD..."
    echo ""

    START_TIME=$(date +%s)

    # general (version independent) pages: built together with the newest release, unless -g/-G are given
    if [ "$GENERAL_MODE" = "auto" ]; then
        GENERAL_MODE=$(python3 doc/ford/update_versions.py "$OUTPUT_ROOT" "$DOC_VERSION" --general-needed)
    fi

    run_ford release "$OUTPUT_DIR" || exit 1
    if [ "$GENERAL_MODE" = "yes" ]; then
        print_info "Generating the general documentation..."
        run_ford general "$OUTPUT_ROOT/general" || exit 1
    else
        print_info "General documentation not regenerated ($DOC_VERSION is not the newest release; use -g to force)"
    fi

    END_TIME=$(date +%s)
    DURATION=$((END_TIME - START_TIME))

    echo ""
    print_success "Documentation generated in ${DURATION} seconds"

    # Update the list of versions and the landing page
    if [ -f "doc/ford/update_versions.py" ]; then
        print_info "Updating the list of documentation versions..."
        python3 doc/ford/update_versions.py "$OUTPUT_ROOT" "$DOC_VERSION"
    fi
}

show_statistics() {
    print_info "Documentation statistics:"
    
    if [ -d "$OUTPUT_DIR" ]; then
        NUM_HTML_FILES=$(find "$OUTPUT_DIR" -name "*.html" 2>/dev/null | wc -l | tr -d ' ')
        NUM_PAGE_FILES=$(find "$OUTPUT_DIR" -name "*.html" -path "*/page/*" 2>/dev/null | wc -l | tr -d ' ')
        TOTAL_SIZE=$(du -sh "$OUTPUT_DIR" 2>/dev/null | cut -f1)
        
        echo "  📄 HTML files: $NUM_HTML_FILES"
        echo "  📖 Documentation pages: $NUM_PAGE_FILES"
        echo "  💾 Total size: $TOTAL_SIZE"
    fi
    
    echo ""
}

open_documentation() {
    print_info "Opening documentation in browser..."
    
    INDEX_FILE="$OUTPUT_DIR/index.html"
    
    if [ ! -f "$INDEX_FILE" ]; then
        print_error "Documentation index file not found!"
        exit 1
    fi
    
    # Detect OS and open browser
    case "$(uname -s)" in
        Darwin*)
            open "$INDEX_FILE"
            ;;
        Linux*)
            if command -v xdg-open &> /dev/null; then
                xdg-open "$INDEX_FILE" &
            elif command -v firefox &> /dev/null; then
                firefox "$INDEX_FILE" &
            else
                print_warning "Could not detect browser. Please open manually:"
                echo "  file://$SCRIPT_DIR/$INDEX_FILE"
            fi
            ;;
        *)
            print_warning "Unknown OS. Please open manually:"
            echo "  file://$SCRIPT_DIR/$INDEX_FILE"
            ;;
    esac
    
    print_success "Documentation opened in browser"
}

serve_documentation() {
    print_info "Serving documentation on http://localhost:8000"
    echo "Press Ctrl+C to stop the server"
    echo ""
    
    if [ ! -d "$OUTPUT_DIR" ]; then
        print_error "Documentation not found! Generate it first."
        exit 1
    fi
    
    # serve the root folder, so that the version switcher finds versions.json
    echo "Documentation version $DOC_VERSION: http://localhost:8000/$DOC_VERSION/index.html"
    cd "$OUTPUT_ROOT"
    python3 -m http.server 8000 --bind 127.0.0.1
}

################################################################################
# Parse command line arguments
################################################################################

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_help
            exit 0
            ;;
        -o|--open)
            OPEN_BROWSER=true
            shift
            ;;
        -c|--clean)
            CLEAN_FIRST=true
            shift
            ;;
        -v|--verbose)
            VERBOSE=true
            shift
            ;;
        -s|--serve)
            SERVE_DOCS=true
            shift
            ;;
        -g|--general)
            GENERAL_MODE=yes
            shift
            ;;
        -G|--no-general)
            GENERAL_MODE=no
            shift
            ;;
        -V|--version)
            if [ -z "$2" ]; then
                print_error "Option $1 needs an argument"
                exit 1
            fi
            DOC_VERSION="$2"
            shift 2
            ;;
        *)
            print_error "Unknown option: $1"
            echo "Use -h or --help for usage information"
            exit 1
            ;;
    esac
done

################################################################################
# Main execution
################################################################################

print_header

# Documentation version and output folders
if [ -z "$DOC_VERSION" ]; then
    DOC_VERSION=$(sed -n 's/^version: *//p' .ford | head -n1 | tr -d ' \r')
fi
if ! [[ "$DOC_VERSION" =~ ^[A-Za-z0-9._-]+$ ]]; then
    print_error "Invalid documentation version: '$DOC_VERSION'"
    exit 1
fi
OUTPUT_ROOT="doc/ford_output"
OUTPUT_DIR="$OUTPUT_ROOT/$DOC_VERSION"
print_info "Documentation version: $DOC_VERSION  ->  $OUTPUT_DIR"
echo ""

# Check dependencies
check_dependencies

# Clean if requested
if [ "$CLEAN_FIRST" = true ]; then
    clean_documentation
fi

# Generate documentation
generate_documentation

# Show statistics
show_statistics

# Open in browser if requested
if [ "$OPEN_BROWSER" = true ]; then
    open_documentation
fi

# Serve if requested
if [ "$SERVE_DOCS" = true ]; then
    serve_documentation
fi

DOC_DIR="$SCRIPT_DIR/doc"
echo "🔧 Injecting custom sidebar navigation..."
python3 "$DOC_DIR/inject-sidebar-script.py"

# Final message
echo -e "${GREEN}╔════════════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║${NC}  ✅ Documentation generation complete!                         ${GREEN}║${NC}"
echo -e "${GREEN}╚════════════════════════════════════════════════════════════════╝${NC}"
echo ""
echo "📖 View documentation at: $OUTPUT_DIR/index.html"
echo ""
echo "📝 To serve documentation locally:"
echo "   ./generate_docs.sh -s"
echo ""

exit 0
