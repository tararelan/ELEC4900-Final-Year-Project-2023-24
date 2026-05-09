function preprocessedVideo = VideoPreprocessing(folder, filename, extension)
    videoFile = strcat(folder, '\', filename, extension);
    outputVideoFile = strcat(folder, '\Processed Videos\', filename, "_processed.mp4");
    disp(videoFile);
    disp(outputVideoFile);
    
    videoReader = VideoReader(videoFile);
    
    originalFPS = videoReader.FrameRate;
    background = readFrame(videoReader);                                            % Read the first frame as the background frame
    background = rgb2gray(background);                                              % Convert the background frame to grayscale
    
    videoWriter = VideoWriter(outputVideoFile, 'MPEG-4');                           % Create a VideoWriter object to write the processed video
    videoWriter.FrameRate = originalFPS;
    open(videoWriter);                                                              % Open the video writer for writing
    
    backgroundUpdateRate = 1;                                                       % Rate at which the background is updated
    backgroundSmoothingFactor = 1;                                                  % Smoothing factor for the background update
    gaussianFilterStd = 1;                                                          % Standard deviation for the Gaussian filter
    medianFilterSize = [10 10];                                                     % Size of the median filter window
    
    while hasFrame(videoReader)
        frame = readFrame(videoReader);                                             % Read the next frame
        grayFrame = rgb2gray(frame);                                                % Convert the frame to grayscale
        normalizedFrame = imadjust(grayFrame);                                      % Normalize the frame
        
        smoothedFrame = imgaussfilt(normalizedFrame, gaussianFilterStd);            % Apply Gaussian smoothing
        
        filteredFrame = medfilt2(smoothedFrame, medianFilterSize);                  % Apply median filtering
        
        foregroundMask = imbinarize(filteredFrame, 'adaptive', 'Sensitivity', 1);   % Generate a foreground mask
        
        enhancedFrame = adapthisteq(filteredFrame);                                 % Enhance the frame using adaptive histogram equalization
        preprocessedFrame = double(enhancedFrame) .* double(foregroundMask);        % Apply the foreground mask
        preprocessedFrame = preprocessedFrame / max(preprocessedFrame(:));          % Normalize the preprocessed frame
        
        % Update the background using a smoothing factor
        background = backgroundSmoothingFactor * double(background) + (1 - backgroundSmoothingFactor) * double(grayFrame);
        
        % Randomly update the background at a given rate
        if rand() < backgroundUpdateRate
            background = double(grayFrame);
        end
        
        writeVideo(videoWriter, preprocessedFrame);
    end
    
    close(videoWriter);
    preprocessedVideo = outputVideoFile;
end