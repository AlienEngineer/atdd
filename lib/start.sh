#!/usr/bin/env bash
set -euo pipefail

start() {
    local dir="$1"
    local test_description="$2"
    local file="$3"

    # get working directory before switching to the target directory
    local working_dir=$(pwd)

    cd "$dir"

    # if the file doesn't exist, create it with the necessary folders
    if [ ! -f "$file" ]; then
        mkdir -p "$(dirname "$file")"
        touch "$file"
        echo "Created file: $file"
        # add the baseline for the test file
        echo "import 'package:flutter_test/flutter_test.dart';" > "$file"
        echo "" >> "$file"
        echo "void main() {" >> "$file"
        echo "  test('$test_description', () {" >> "$file"
        echo "    // TODO: implement test" >> "$file"
        echo "  });" >> "$file"
        echo "}" >> "$file"
    fi

    # find the copilot-instructions.md file
    find . -name "copilot-instructions.md" -print -quit | grep -q . || {
        echo "copilot was not initialized in this project. I'll initialize it for you."
        copilot init

        echo "copilot was initialized. Please add the instructions for copilot in the copilot-instructions.md to make it more aligned with your needs."
    }


    echo "Creating a test for the following description: $test_description in the file: $file"
        
    echo "Running Copilot to implement the failing tests..."
    local copilot_output=$(copilot -p "
        Only write on the file: $file. Don't change any other file. Implement a test for the following description: $test_description.
        The test should have only the necessary code to make the test fail. Don't write any implementation code, only write the test code that is necessary to make the test fail.
        Even if we need to create a new class it should be done in a second iteration not on the first pass.
        " --allow-tool 'write')

    flutter test "$file"

    cd "$working_dir"
}
