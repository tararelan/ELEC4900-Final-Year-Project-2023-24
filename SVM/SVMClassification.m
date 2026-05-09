%% Data
% Load and preprocess the data
data = readtable('Data Clusters.xlsx');
X = data(:, {'Youngs', 'Poissons'});
X = table2array(X);
y = data.Cluster;

%% Initialisation
C_values = [0.1, 1, 10];
kernel_types = {'linear', 'polynomial', 'rbf'};

rng(4900);
cv = cvpartition(numel(y), 'HoldOut', 0.2);
X_train = X(training(cv), :);
y_train = y(training(cv));
X_remaining = X(test(cv), :);
y_remaining = y(test(cv));

cv_remaining = cvpartition(numel(y_remaining), 'HoldOut', 0.5);
X_test = X_remaining(test(cv_remaining), :);
y_test = y_remaining(test(cv_remaining));
X_val = X_remaining(training(cv_remaining), :);
y_val = y_remaining(training(cv_remaining));

trainAccuracy = zeros(numel(C_values), numel(kernel_types));
valAccuracy = zeros(numel(C_values), numel(kernel_types));
testAccuracy = zeros(numel(C_values), numel(kernel_types));
trainLoss = zeros(numel(C_values), numel(kernel_types));
valLoss = zeros(numel(C_values), numel(kernel_types));
testLoss = zeros(numel(C_values), numel(kernel_types));

%% SVM Classification
% Loop over different C values and kernel types
for i = 1:numel(C_values)
    for j = 1:numel(kernel_types)
        % Train SVM model
        svmModel = fitcsvm(X_train, y_train, 'KernelFunction', kernel_types{j}, 'BoxConstraint', C_values(i));

        % Predict labels for training, validation, and test sets
        y_train_pred = predict(svmModel, X_train);
        y_val_pred = predict(svmModel, X_val);
        y_test_pred = predict(svmModel, X_test);

        % Compute accuracy for training, validation, and test sets
        trainAccuracy(i, j) = sum(y_train_pred == y_train) / numel(y_train);
        valAccuracy(i, j) = sum(y_val_pred == y_val) / numel(y_val);
        testAccuracy(i, j) = sum(y_test_pred == y_test) / numel(y_test);

        % Compute hinge loss for training, validation, and test sets
        trainLoss(i, j) = HingeLoss(y_train, svmModel.predict(X_train));
        valLoss(i, j) = HingeLoss(y_val, svmModel.predict(X_val));
        testLoss(i, j) = HingeLoss(y_test, svmModel.predict(X_test));
    end
end

%% Output
disp('Training Accuracy:');
disp(array2table(trainAccuracy, 'VariableNames', kernel_types, 'RowNames', string(C_values)));
disp('Validation Accuracy:');
disp(array2table(valAccuracy, 'VariableNames', kernel_types, 'RowNames', string(C_values)));
disp('Test Accuracy:');
disp(array2table(testAccuracy, 'VariableNames', kernel_types, 'RowNames', string(C_values)));
disp('Training Loss:');
disp(array2table(trainLoss, 'VariableNames', kernel_types, 'RowNames', string(C_values)));
disp('Validation Loss:');
disp(array2table(valLoss, 'VariableNames', kernel_types, 'RowNames', string(C_values)));
disp('Test Loss:');
disp(array2table(testLoss, 'VariableNames', kernel_types, 'RowNames', string(C_values)));

%% Plot
% Train SVM model with the best hyperparameters
bestSVM = fitcsvm(X_train, y_train, 'KernelFunction', kernel_types{2}, 'BoxConstraint', C_values(1), 'Solver', 'L1QP');

% Save the bestSVM model
save('bestSVM.mat', 'bestSVM');

% Get support vectors
supportVectors = bestSVM.SupportVectors;
supportVectorLabels = y_train(bestSVM.IsSupportVector);

figure;
gscatter(X(:, 1), X(:, 2), y, 'rb', 'osd');
hold on;

% Plot support vectors
plot(supportVectors(supportVectorLabels == 1, 1), supportVectors(supportVectorLabels == 1, 2), 'bo', 'MarkerSize', 15);
plot(supportVectors(supportVectorLabels == 2, 1), supportVectors(supportVectorLabels == 2, 2), 'ro', 'MarkerSize', 15);

% Draw decision boundary
slope = (supportVectors(2,2) - supportVectors(1,2)) / (supportVectors(2,1) - supportVectors(1,1));
intercept = supportVectors(1,2) - slope * supportVectors(1,1);
xDecision = linspace(min(X(:, 1)), max(X(:, 1)), 100);
yDecision = slope * xDecision + intercept;

yDecision(yDecision < 0.492) = 0.492;
yDecision(yDecision > 0.501) = 0.501;

plot(xDecision, yDecision, 'k', 'LineWidth', 2);

ylim([0.492, 0.501]);
ax = gca;
ax.FontSize = 15;
title('SVM Result', 'FontSize', 25);
xlabel('Young''s Modulus (\muN/m)', 'FontSize', 20);
ylabel('Poisson''s Ratio', 'FontSize', 20);
legend('Cluster 1 (Healthy)', 'Cluster 2 (Unhealthy)', 'Support Vectors (Cluster 1)', 'Support Vectors (Cluster 2)', 'Decision Boundary', 'FontSize', 20);

hold off;