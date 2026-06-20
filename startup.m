function startup
% startup - for Sticks_Analysis

fprintf('Current folder: %s\n',pwd);

print_hyperlink("run_all_experiments(100)","Run 100 experiments and write results to XLS file")
print_hyperlink("run_all_experiments(1000)","Run 1000 experiments and write results to XLS file")
print_hyperlink("run_all_experiments(10000)","Run 10000 experiments and write results to XLS file")
print_hyperlink("build_run_stick_experiment_mex","Rebuild the mex function from C++ code")
print_hyperlink("edit 'get_sticks_goals.m'","View/modify list of sticks to be analyzed")
print_hyperlink("parse_stick_goals","Try parsing the sticks defines in 'get_sticks_goals.m'")

end % function startup

%---------------------------------------------------------------
% print_hyperlink
function print_hyperlink(cmd, description)
% Define the variables
% Print the hyperlink with its description
fprintf('<a href="matlab:%s">%s</a> - %s\n', cmd, cmd, description);

end % function print_hyper_link

