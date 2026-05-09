function [numCells, largestInd, dataBBox, tracks, lostTracks] = CellTracker(filename, folder)

    input_file = strcat(folder, '\', filename);

    disp(input_file);

    obj = setupSystemObjects();
    tracks = initializeTracks();
    lostTracks = initializeTracks();
    nextId = 1;
    dataBBox = zeros(1, 4);

    se90 = strel('line', 3, 90);
    se0 = strel('line', 3, 0);
    seD = strel('disk', 1);

    numCells = 0;
    largestInd = 0;

    outputVideo_mask = VideoWriter(fullfile(strcat('C:\Users\tararelan\OneDrive\Documents\MATLAB\ELEC4900\Output\', filename, ' output.avi')));
    outputVideo_mask.FrameRate = obj.reader.FrameRate;
    open(outputVideo_mask);
    framecount = 0;

    while hasFrame(obj.reader)
        frame = readFrame(obj.reader);                                                          % Read current fame
        framecount = framecount + 1;
        [centroids, bboxes, mask] = detectObjects(frame);                                       % Detect cell objects in the frame
        predictNewLocationsOfTracks();                                                          % Predict the new locations of existing tracks
        [assignments, unassignedTracks, unassignedDetections] = detectionToTrackAssignment();   % Assign detected objects to existing tracks
        updateAssignedTracks();                                                                 % Update assigned tracks with new detections
        updateUnassignedTracks();
        deleteLostTracks();
        createNewTracks();
        trackSpeed();
        trackDiameter();
        
        displayTrackingResults();
        
    end

%% Function to setup video reader, players, foreground detector, and blob analyser objects.
    function obj = setupSystemObjects()
        obj.reader = VideoReader(input_file);

        videoWidth = obj.reader.Width;
        videoHeight = obj.reader.Height;

        obj.maskPlayer = vision.VideoPlayer('Position', [740, 400, 700, 400]);
        obj.videoPlayer = vision.VideoPlayer('Position', [20, 400, 700, 400]);
        
        % Create foreground detector object
        obj.detector = vision.ForegroundDetector('NumGaussians', 3, ...
            'NumTrainingFrames', 200, 'MinimumBackgroundRatio', 0.5, ...
            'LearningRate', 0.0000001);
        
        % Create blob analyser object
        obj.blobAnalyser = vision.BlobAnalysis('BoundingBoxOutputPort', true, ...
            'AreaOutputPort', true, 'CentroidOutputPort', true, ...
            'MinimumBlobArea', 700, 'MaximumBlobArea', 5000, 'ExcludeBorderBlobs', true);
    end

%% Function to initialise tracks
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

%% Function to detect cell objects in frame
    function [centroids, bboxes, mask] = detectObjects(frame)
        mask = obj.detector.step(frame);                        % Detect foreground pixels
        
        mask = imdilate(mask, [se90 se0]);
        mask = imfill(mask, 'holes');
        mask = imerode(mask, seD);
        mask = imerode(mask, seD);
        mask = imerode(mask, seD);
        mask = imerode(mask, seD);
        
        [~, centroids, bboxes] = obj.blobAnalyser.step(mask);   % Perform blob analysis to find connected components
    end

%% Function to predict the new locations of existing tracks
    function predictNewLocationsOfTracks()
        for i = 1:length(tracks)
            bbox = tracks(i).bbox(end, :);
            
            predictedCentroid = predict(tracks(i).kalmanFilter);                        % Predict the next location of the track
            
            predictedCentroid = int32(predictedCentroid) - bbox(3:4) / 2;               % Find the midpoint of the centroid and location of the cell
            tracks(i).bbox = cat(1, tracks(i).bbox, [predictedCentroid, bbox(3:4)]);    % Update the track's predicted centroid
        end
    end

%% Function to assign detected objects to existing tracks
    function [assignments, unassignedTracks, unassignedDetections] = detectionToTrackAssignment()
        nTracks = length(tracks);
        nDetections = size(centroids, 1);
        
        cost = zeros(nTracks, nDetections);     % Initialise cost matrix between tracks and detections
        for i = 1:nTracks
            cost(i, :) = distance(tracks(i).kalmanFilter, centroids);
        end
        
        costOfNonAssignment = 10;
        [assignments, unassignedTracks, unassignedDetections] = assignDetectionsToTracks(cost, costOfNonAssignment);
    end

%% Function to update the assigned tracks with new detections
    function updateAssignedTracks()
        numAssignedTracks = size(assignments, 1);
        for i = 1:numAssignedTracks
            trackIdx = assignments(i, 1);
            detectionIdx = assignments(i, 2);
            centroid = centroids(detectionIdx, :);
            bbox = bboxes(detectionIdx, :);
            
            correct(tracks(trackIdx).kalmanFilter, centroid);
            
            % Updating the bounding box coordinates, age, total visible counts, consecutive invisible counts, and valid frames
            tracks(trackIdx).bbox = cat(1, tracks(trackIdx).bbox(1:end-1, :), bbox);
            tracks(trackIdx).age = tracks(trackIdx).age + 1;
            tracks(trackIdx).totalVisibleCount = tracks(trackIdx).totalVisibleCount + 1;
            tracks(trackIdx).consecutiveInvisibleCount = 0;
            tracks(trackIdx).validFrame = [tracks(trackIdx).validFrame, 1];
        end
    end

%% Function to update unassigned tracks
    function updateUnassignedTracks()
        for i = 1:length(unassignedTracks)
            ind = unassignedTracks(i);
            tracks(ind).age = tracks(ind).age + 1;
            tracks(ind).consecutiveInvisibleCount = tracks(ind).consecutiveInvisibleCount + 1;  % Increment the consecutive invisible count of the track
            tracks(ind).validFrame = [tracks(ind).validFrame, 0];                               % Update the consecutive invisible count of the track
        end
    end

%% Function to delete lost tracks
    function deleteLostTracks()
        if isempty(tracks)
            return;
        end
        
        invisibleForTooLong = 20;
        ageThreshold = 8;
        
        ages = [tracks(:).age];
        totalVisibleCounts = [tracks(:).totalVisibleCount];                                                                 % Get the visibility count of all tracks
        visibility = totalVisibleCounts ./ ages;
        
        lostInds = (ages < ageThreshold & visibility < 0.1) | [tracks(:).consecutiveInvisibleCount] >= invisibleForTooLong; % Find the tracks with a consecutive invisible counts exceeding 8
        
        lostTrackThisRound = tracks(lostInds);
        for i = 1:length(lostTrackThisRound)
            lostTracks(end+1) = lostTrackThisRound(i);
        end
        tracks = tracks(~lostInds);                                                                                         % Delete lost tracks
    end

%% Function to create new tracks
    function createNewTracks()
        % Initialise centroids and bounding boxes
        centroids = centroids(unassignedDetections, :);
        bboxes = bboxes(unassignedDetections, :);
        
        for i = 1:size(centroids, 1)
            centroid = centroids(i, :);
            bbox = bboxes(i, :);
            
            kalmanFilter = configureKalmanFilter('ConstantAcceleration', centroid, [200, 50, 50], [100, 25, 50], 100);  % Initialise the Kalman Filter
            
            newTrack = struct(...
                'id', nextId, ...
                'bbox', bbox, ...
                'kalmanFilter', kalmanFilter, ...
                'age', 1, ...
                'totalVisibleCount', 1, ...
                'consecutiveInvisibleCount', 0, ...
                'startFrame', framecount, ...
                'validFrame', uint8(1), ...
                'speed', 0, ...
                'diameterX', [], ...
                'diameterY', [], ...
                'maxChangeIdX', 0, ...
                'maxChangeIdY', 0);
            
            tracks(end + 1) = newTrack;
            nextId = nextId + 1;
        end
    end
    
%% Function to track the speed of each cell
    function trackSpeed()
        for i = 1:length(tracks)
            bbox = tracks(i).bbox;
            numFrames = size(bbox, 1);
            speeds = [];
            fps = 160;                                                  % Frames per second of the camera

            if numFrames >= 2
                distances = sqrt(sum(diff(bbox(:, 1:2)).^2, 2));        % Calculating the Euclidean distance between two consecutive bounding box coordinates
                
                timeGaps = double(diff(tracks(i).validFrame)) / fps;    % Calculating the time by dividing the number of frames the cell is in by the FPS
                
                speeds = distances ./ timeGaps;                         % Divide distance by time to get speed
            end
            
            speeds = speeds(~isnan(speeds));
            
            if ~isempty(speeds)
                tracks(i).speed = median(speeds);                       % Take the median speed as the final speed
            else
                tracks(i).speed = NaN;
            end
        end
    end

%% Function to track the change in diameter of the cell
    function trackDiameter()
        for i = 1:length(tracks)
            bbox = tracks(i).bbox;
            diametersX = bbox(:, 4);
            initialDiameterX = diametersX(1);
            changeInDiameterX = diametersX - initialDiameterX;  % Calculate the change in x diameter relative to the first x diameter recorded
    
            [~, maxChangeIdX] = max(abs(changeInDiameterX));    % Find the index with the greatest change in x diameter

            tracks(i).diameterX = [diametersX, changeInDiameterX];
            tracks(i).maxChangeIdX = maxChangeIdX;
    
            % Do the same as above but for the y diameter
            diametersY = bbox(:, 3);
            initialDiameterY = diametersY(1);
            changeInDiameterY = diametersY - initialDiameterY;
    
            [~, maxChangeIdY] = max(changeInDiameterY);
            
            tracks(i).diameterY = [diametersY, changeInDiameterY];
            tracks(i).maxChangeIdY = maxChangeIdY;
        end
    end

%% Function to display the tracking results
    function displayTrackingResults()
        % Convert the frame and mask to uint8 for visualisation
        % frame = im2uint8(frame);
        mask = uint8(repmat(mask, [1, 1, 3])) .* 255;
        
        minVisibleCount = 8;
        if ~isempty(tracks)

            reliableTrackInds = [tracks(:).totalVisibleCount] > minVisibleCount;    % Finding all indixes of the reliable tracks (where the total visible count is greater than the minimum threshold)
            reliableTracks = tracks(reliableTrackInds);
            
            if ~isempty(reliableTracks)
                
                ids = int32([reliableTracks(:).id]);
                idsT = ids';
                
                for i = 1:size(idsT)
                    if largestInd < idsT(i)
                        numCells = numCells + 1;
                        largestInd = idsT(i);
                    end
                end

                bboxes = [];
                for i = 1:size(idsT)
                    bboxes = cat(1, bboxes, reliableTracks(i).bbox(end, :));
                end
                
                dataBBox = cat(1, dataBBox, bboxes);
                
                labels = cellstr(int2str(ids'));
                predictedTrackInds = [reliableTracks(:).consecutiveInvisibleCount] > 0;
                isPredicted = cell(size(labels));
                isPredicted(predictedTrackInds) = {' predicted'};
                labels = strcat(labels, isPredicted);
                
                frame = insertObjectAnnotation(frame, 'rectangle', bboxes, labels); % Draw the bounding boxes around the tracked cells
            end
        end
        
        % Display the frame and mask
        obj.maskPlayer.step(mask);
        obj.videoPlayer.step(frame);
        
        writeVideo(outputVideo_mask, mask);
    end

    close(outputVideo_mask);

    function updated_image = huidubianhuan(image, C, X)
        image = im2double(image);
        updated_image = C*(image.^X);
    end

end