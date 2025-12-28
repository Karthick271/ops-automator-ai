#!/bin/bash


# Default ops_log file
DEFAULT_LOG_FILE="/var/ops_log/my_server_setup-script.ops_log"
DEBUG_MODE=false  # Enable to include line numbers using `caller`

# Ensure the ops_log file exists and is writable
if [ ! -f "$DEFAULT_LOG_FILE" ]; then
    echo "Creating ops_log file at $DEFAULT_LOG_FILE..."
    sudo touch "$DEFAULT_LOG_FILE"
    sudo chmod 666 "$DEFAULT_LOG_FILE"
    if [ $? -ne 0 ]; then
        echo "Failed to create ops_log file at $DEFAULT_LOG_FILE. Exiting."
        exit 1
    fi
    echo "Log file created and writable."
else
    sudo chmod 777 "$DEFAULT_LOG_FILE"
    echo "Log file permissions updated to writable."
fi

# Function to ops_log messages with optional debug details
ops_log() {
    local MESSAGE="$1"
    local LOG_FILE="${2:-$DEFAULT_LOG_FILE}"
    local METHOD_NAME="${FUNCNAME[1]}"  # Caller function name

    if [ "$DEBUG_MODE" = true ]; then
        local CALLER_INFO
        CALLER_INFO=$(caller 0)
        local LINE_NUMBER=$(echo "$CALLER_INFO" | awk '{print $1}')
        METHOD_NAME=$(echo "$CALLER_INFO" | awk '{print $2}')
        echo "$(date '+%Y-%m-%d %H:%M:%S') [${METHOD_NAME}:${LINE_NUMBER}] $MESSAGE" | tee -a "$LOG_FILE"
    else
        echo "$(date '+%Y-%m-%d %H:%M:%S') [${METHOD_NAME}] $MESSAGE" | tee -a "$LOG_FILE"
    fi
}

# # File to track the last email details
# LAST_EMAIL_FILE="/tmp/last_email_sent"
# # EMAIL_INTERVAL=600  # Minimum time between emails in seconds (10 minutes)
# EMAIL_INTERVAL=3600  # Minimum time between emails in seconds (1 hour)

# Function to send email with default recipients and CC support
ops_send_email() {
  
    local SUBJECT="$1"
    local BODY="$2"
    local RECIPIENTS="${3:-nrk.karthicknrk@gmail.com beingpranesh@gmail.com}"  # Default recipients if not provided
    local CC_RECIPIENTS="$4"  # Optional CC recipients
    local FROM="${5:-team@example.com}"  # Default sender email address

    ops_log "DEBUG: ops_send_email started for subject: '$SUBJECT'"

    # Normalize recipient lists: convert space-separated to comma-separated
    RECIPIENTS=$(echo "$RECIPIENTS" | tr ' ' ',')
    CC_OPTION=""
        # Debug ops_log for normalized recipients
    ops_log "DEBUG: Normalized recipients: $RECIPIENTS"
    if [ -n "$CC_RECIPIENTS" ]; then
        CC_RECIPIENTS=$(echo "$CC_RECIPIENTS" | tr ' ' ',')  # Normalize CC list
        CC_OPTION="-c $CC_RECIPIENTS"
    fi


    #  # Rate limiting and repeated subject check
    # local CURRENT_TIME=$(date +%s)
    # local LAST_SUBJECT=""
    # local LAST_EMAIL_TIME=0

    # if [ -f "$LAST_EMAIL_FILE" ]; then
    #     IFS='|' read -r LAST_EMAIL_TIME LAST_SUBJECT < "$LAST_EMAIL_FILE"
    # fi

    # if (( CURRENT_TIME - LAST_EMAIL_TIME < EMAIL_INTERVAL )); then
    #     if [ "$SUBJECT" == "$LAST_SUBJECT" ]; then
    #         ops_log "Skipping email. Subject is repeated and within the $EMAIL_INTERVAL-second window."
    #         return
    #     fi
    # fi

    # Send the email
    echo "$BODY" | mail -s "$SUBJECT" $CC_OPTION -a "From: $FROM" $RECIPIENTS

     # Check the result
    if [ $? -eq 0 ]; then
        echo "$CURRENT_TIME|$SUBJECT" > "$LAST_EMAIL_FILE"  # Update last email timestamp and subject
        ops_log "Email sent successfully to $RECIPIENTS"
        [ -n "$CC_RECIPIENTS" ] && echo "CC'd to $CC_RECIPIENTS"
    else
        ops_log "Failed to send email to $RECIPIENTS"
    fi
}
 
 
 