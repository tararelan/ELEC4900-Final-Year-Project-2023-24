function tracks = DataAnalysis(filename, folder)
    
    processed_filename = filename;
    processed_folder = folder;
    
    % processed_video = VideoPreprocessing(folder, filename, extension);
    
    [numCells, largestInd, dataBBox, tracks, lostTracks] = CellTracker(processed_filename, processed_folder);
    
    close all;
    
    % Combine lostTracks and tracks into a single array
    allTracks = [lostTracks, tracks];
    
    % Initialize an array to store cluster data
    clusterDatas = initializeClusterDatas();
    
    % Iterate over each track in allTracks
    for i = 1:size(allTracks, 2)
        track = allTracks(i);
        
        % Calculate the centroid coordinates for the track's bounding box
        centroidX = double(track.bbox(:, 1) + track.bbox(:, 3)/2);
        centroidY = double(track.bbox(:, 2) + track.bbox(:, 3)/2);
        centroid = [centroidX centroidY];
        
        % Skip tracks with less than 3 centroid coordinates
        if size(centroid, 1) < 3
            continue;
        end
        
        % Perform k-means clustering on the centroid coordinates with 3 clusters
        [idx, c, sumd] = kmeans(centroid, 3, 'Distance', 'cityblock');
        
        % Count the number of points in each cluster
        count = [sum(idx(:) == 1); sum(idx(:) == 2); sum(idx(:) == 3)];
        
        % Calculate the average distance of points in each cluster to its centroid
        averageDistance = sumd./count;
        
        % Create a struct to store cluster data for the current track
        clusterData = struct( ...
            'id', track.id, ...
            'clusterCentroid', c, ...
            'averageDistance', averageDistance, ...
            'centroidStd', std(averageDistance), ...
            'maxDistance', max(averageDistance), ...
            'minDistance', min(averageDistance));
        
        % Add the cluster data to the clusterDatas array
        clusterDatas(end+1) = clusterData;
    end
    
    % Find cluster data for trapped cells based on certain conditions
    trappedClusterDataInd = [clusterDatas(:).centroidStd] > 10 & [clusterDatas(:).maxDistance] < 90 ...
        & [clusterDatas(:).minDistance] > 1;
    trappedClusterData = clusterDatas(trappedClusterDataInd);
    
    % Initialize an array to store potential centroid coordinates
    potentialCentroid = [];
    
    % Iterate over trappedClusterData
    for i = 1:sum(trappedClusterDataInd)
        % Find the average distance and cluster centroid of the current trapped cluster
        ind = [trappedClusterData(i).averageDistance] == min(trappedClusterData(i).averageDistance);
        a = trappedClusterData(i).clusterCentroid(ind, :);
        
        % Append the centroid coordinates to the potentialCentroid array
        potentialCentroid = cat(1, potentialCentroid, a);
    end
    
    % Perform k-means clustering on potentialCentroid to find a single cluster
    [idx1, C, sumd] = kmeans(potentialCentroid, 1, 'Distance', 'cityblock');
    
    % Extract trapped cells based on the centroid of the single cluster
    trappedCells = extractTrappedCells(C, allTracks, 2);
    
    % Function to initialize the clusterDatas array
    function clusterDatas = initializeClusterDatas()
        clusterDatas = struct( ...
            'id', {}, ...
            'clusterCentroid', {}, ...
            'averageDistance', {}, ...
            'centroidStd', {}, ...
            'maxDistance', {}, ...
            'minDistance', {});
    end
    
    % Function to initialize the tracks array
    function tracks = initializeTracks()
        tracks = struct(...
            'id', {}, ...
            'bbox', {}, ...
            'kalmanFilter', {}, ...
            'age', {}, ...
            'totalVisibleCount', {}, ...
            'consecutiveInvisibleCount', {}, ...
            'startFrame', {}, ...
            'validFrame', {}, ...
            'speed', {}, ...
            'diameterX', {}, ...
            'diameterY', {}, ...
            'maxChangeIdX', {}, ...
            'maxChangeIdY', {});
    end
    
    % Function to extract trapped cells based on cluster centroids
    function trappedCells = extractTrappedCells(c, allTracks, plotOption)
        tolerance = 6;
        minConnectArea = 4;
        trappedCells = initializeTracks();
        ncolor = 1;
    
        % Iterate over each centroid in c
        for i = 1:size(c, 1)
            % Iterate over each track in allTracks
            for j = 1:size(allTracks, 2)
                track = allTracks(j);
                
                % Calculate the centroid coordinates for the track's bounding box
                centroidX = double(track.bbox(:, 1) + track.bbox(:, 3)/2);
                centroidY = double(track.bbox(:, 2) + track.bbox(:, 3)/2);
                xSatisfied = centroidX < c(i, 1) + tolerance & centroidX > c(i, 1) - tolerance;
                ySatisfied = centroidY < c(i, 2) + tolerance & centroidY > c(i, 2) - tolerance;
                satisfied = xSatisfied & ySatisfied;
                [L, n] = bwlabel(satisfied);
                for k = 1:n
                    [row, col] = find(L == k);
                    count = size(col, 1);
                    
                    if count >= minConnectArea
                        trappedCells(end+1) = track;
                        
                        if plotOption == 1
                            
                            subplot(3,1,1);
                            scatter(track.bbox(row, 3), track.bbox(row, 4), 'filled');hold on;
                            xlim([0, 100]); ylim([20, 100]); title('trapped cells size');
                            xlabel('width'); ylabel('height');
                            
                            subplot(3,1,2);
                            scatter(track.bbox(1:row(1), 3), track.bbox(1:row(1), 4), 'filled');hold on;
                            xlim([0, 100]); ylim([20, 100]); title('before trapped cell size');
                            xlabel('width'); ylabel('height');
                            
                            subplot(3,1,3);
                            scatter(track.bbox(row(end)+1:end, 3), track.bbox(row(end)+1:end, 4), 'filled');hold on;
                            xlim([0, 100]); ylim([20, 100]); title('after trapped cell size');
                            xlabel('width'); ylabel('height');
                            
                            
                        else
                            subplot(3,1,1);
                            scatter(mean(track.bbox(row, 3)), mean(track.bbox(row, 4)), 30, [ncolor/20, 1-ncolor/20, 1-ncolor/20],'filled');hold on;
                            xlim([0, 100]); ylim([20, 100]); title('trapped cells size');
                            xlabel('width'); ylabel('height');
                            
                            subplot(3,1,2);
                            scatter(mean(track.bbox(1:row(1), 3)), mean(track.bbox(1:row(1), 4)), 30, [ncolor/20, 1-ncolor/20, 1-ncolor/20], 'filled');hold on;
                            xlim([0, 100]); ylim([20, 100]); title('before trapped cell size');
                            xlabel('width'); ylabel('height');
                            
                            subplot(3,1,3);
                            scatter(mean(track.bbox(row(end)+1:end, 3)), mean(track.bbox(row(end)+1:end, 4)), 30, [ncolor/20, 1-ncolor/20, 1-ncolor/20], 'filled');hold on;
                            xlim([0, 100]); ylim([20, 100]); title('after trapped cell size');
                            xlabel('width'); ylabel('height');
                            
                        end
                        ncolor = ncolor + 1;
                        
                        break;
                    end
                end
            end
        end
    end
end