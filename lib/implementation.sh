#!/usr/bin/env bash
set -euo pipefail

implementation() {
    local dir="$1"

    echo "Starting ATDD environment in directory: $dir"

    # get working directory before switching to the target directory
    local working_dir=$(pwd)

    local tpp=$(cat "$(dirname "$0")/../lib/tpp.md")
    local steps=$(cat "$(dirname "$0")/../lib/steps.md")

    cd "$dir"

    # find the copilot-instructions.md file
    find . -name "copilot-instructions.md" -print -quit | grep -q . || {
        echo "copilot was not initialized in this project. I'll initialize it for your."
        copilot init

        echo "copilot was initialized. Please add the instructions for copilot in the copilot-instructions.md to make it more aligned with your needs."
    }

    while true; do
        echo "Running Flutter tests..."
        # Execute Flutter Test and capture the output
        local output=$(flutter test 2>&1)
        
        # Check if tests failed by looking for failure message
        local exit_code=0
        if echo "$output" | grep -q "Some tests failed."; then
            echo "Tests failed."
            exit_code=1
        fi
        
        if [ $exit_code -ne 0 ]; then
            # when the tests fail, then we want to run copilot to implement the failing tests
            echo "Running Copilot to implement the failing tests..."
            local copilot_output=$(copilot -p "
            Implement the failing tests with the smallest change possible to make the tests pass. Always try to make the test pass with constants first, and the least generic operations possible. e.g. == should be done prefered over >= in a first iteration. 
            If the tests pass with == there's no need to make it more generic with >=.
            Don't execute the tests, just implement the code to make the tests pass. 
            When multiple tests are failing, first identify which test has the least amount of dependencies and implement what is needed for that test to pass.            
            When you can't determine which is the test with the least amount of dependencies, ask the user which should he tackle first.

            Try to follow Transformation Priority Premise to make the smallest change possible to make the tests pass.
            Find details here:
            $tpp
            Also take into consideration this article:
            $steps

            Never change _test.dart files, only change the implementation files. If there's a need to change the test files, ask the user to do it and explain what needs to be changed and why. When this happens stop with the message 'USER INTERVENTION NEEDED'.            
            this is the output of the tests:
            $output
            " --allow-tool 'write')

            grep -q "USER INTERVENTION NEEDED" <<< "$copilot_output" && {
                echo "Copilot requires user intervention to proceed. Please check the copilot output for details."
                
                # output the last lines after USER INTERVENTION NEEDED
                echo "$copilot_output" | awk '/USER INTERVENTION NEEDED/ {flag=1; next} flag {print}'
                
                break
            }

        else
            echo "All tests passed successfully!"
            cd "$working_dir"
            break
        fi
    done

    cd "$working_dir"
}
