%% Data
dataTable = readtable('Youngs_copy.xlsx');
X = [dataTable.Youngs dataTable.Poissons];

%% Clustering
opts = statset('Display', 'final');

[idx, C] = kmeans(X, 2, 'Distance', 'cityblock', 'Replicates', 5, 'Options', opts);     % Perform k-means clustering

distM = squareform(pdist(X));                                                           % Calculate pairwise distances between points

%% Visualisation
figure;                                                                                 % Plot the clusters and centroids
h1 = plot(X(idx == 1, 1), X(idx == 1, 2), 'r.', 'MarkerSize', 12);                      % Plot points in cluster 1 (unhealthy)
hold on
h2 = plot(X(idx == 2, 1), X(idx == 2, 2), 'b.', 'MarkerSize', 12);                      % Plot points in cluster 2 (healthy)
plot(C(:, 1), C(:, 2), 'kx', 'MarkerSize', 15, 'LineWidth', 3)                          % Plot centroids

ax = gca;
ax.FontSize = 15;
legend([h1, h2, plot(NaN,NaN,'kx', 'MarkerSize', 15, 'LineWidth', 3)],...
        'Unhealthy', 'Healthy', 'Centroids', 'Location', 'NW', 'FontSize', 15)
title('Cluster Assignments Based on Young''s Modulus and Poisson''s Ratio', 'FontSize', 20)
xlabel('Young''s Modulus (\muN/m)', 'FontSize', 15);
ylabel('Poisson''s Ratio', 'FontSize', 15);
hold off

%% Dunn Index
dunn = DunnsCalculation(2, distM, idx);                                                 % Calculate Dunn index to evaluate cluster quality
fprintf('Dunn Index: %f\n', dunn);

%% Write Data
dataTable.Cluster = idx;                                                                % Add cluster assignments to the original data table
writetable(dataTable, 'data_with_clusters.csv');