function loss = HingeLoss(trueLabels, predictedLabels)
    % Compute the element-wise difference between true labels and predicted labels
    difference = 1 - trueLabels .* predictedLabels;
    
    % Apply the element-wise maximum function to obtain the hinge loss
    % If the difference is negative, the hinge loss is set to zero
    % If the difference is positive, the hinge loss is equal to the difference
    hingeLoss = max(0, difference);
    
    % Compute the mean of the hinge losses
    loss = mean(hingeLoss);
end