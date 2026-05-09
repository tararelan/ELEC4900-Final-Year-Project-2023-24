%% Data
data = xlsread('Data Clusters.xlsx', 'Stats');
data_anova = readtable('Data Clusters.xlsx');

%% T-Test
group1_y = data(~isnan(data(2:end, 1)), 1);                 % Extract data for group 1 Young's Modulus
group2_y = data(~isnan(data(2:end, 2)), 2);                 % Extract data for group 2 Young's Modulus

[h_y, p_y, ci_y, stats_y] = ttest2(group1_y, group2_y);     % Perform T-test for Young's Modulus

disp('Young''s Modulus');
disp(['p-value: ', num2str(p_y)]);
disp(['95% Confidence Interval: ', num2str(ci_y(1)), ' ', num2str(ci_y(2))]);

group1_p = data(~isnan(data(2:end, 3)), 3);                 % Extract data for group 1 Poisson's Ratio
group2_p = data(~isnan(data(2:end, 4)), 4);                 % Extract data for group 2 Poisson's Ratio

[h_p, p_p, ci_p, stats_p] = ttest2(group1_p, group2_p);     % Perform T-test for Poisson's Ratio

disp('Poisson''s Ratio');
disp(['p-value: ', num2str(p_p)]);
disp(['95% Confidence Interval: ', num2str(ci_p(1)), ' ', num2str(ci_p(2))]);

%% ANOVA
Youngs = data_anova.Youngs;
Poissons = data_anova.Poissons;
Cluster = data_anova.Cluster;

data = table(Youngs, Poissons, Cluster);

model = fitlm(data, 'Cluster ~ Youngs * Poissons');         % Fit linear model and perform ANOVA
anova_results = anova(model);

disp(anova_results);