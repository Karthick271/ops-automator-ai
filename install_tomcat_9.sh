#!/bin/sh

BASE_DIR=$(pwd)

# Define the source file path
UTILS_PATH="$BASE_DIR/utils"
STATIC_PATH="$BASE_DIR/static"
SETENV_FILE="$STATIC_PATH/setenv.sh"
TOMCAT_VERSION="apache-tomcat-9.0.73"
TOMCAT_DIR="/opt/tomcat"
LATEST_DIR="$TOMCAT_DIR/latest"
set -e

ops_install_tomcat(){

    # Exit immediately if a command exits with a non-zero status

# Dynamically set JAVA_HOME
JAVA_HOME=$(dirname $(dirname $(readlink -f $(which java))))
export JAVA_HOME

# Validate JAVA_HOME
if [ ! -d "$JAVA_HOME" ]; then
    echo "JAVA_HOME directory not found. Ensure Java is installed."
    exit 1
fi

# Check if Tomcat is already installed
if [ -d "$LATEST_DIR" ]; then
    echo "Tomcat seems to be already installed in $LATEST_DIR. Exiting script."
    exit 1
fi

# Create the Tomcat directory if it doesn't exist
sudo mkdir -p $TOMCAT_DIR

# Extract the Tomcat tarball
if [ -f "${TOMCAT_VERSION}.tar.gz" ]; then
    sudo tar -xf ${TOMCAT_VERSION}.tar.gz -C $TOMCAT_DIR
else
    echo "Tomcat tarball not found: ${TOMCAT_VERSION}.tar.gz"
    exit 1
fi

# Create a dedicated Tomcat user if it doesn't exist
if ! id "tomcat" &>/dev/null; then
    sudo useradd -m -U -d $TOMCAT_DIR -s /usr/sbin/nologin tomcat
else
    echo "Tomcat user already exists."
fi

# Create a symbolic link for the latest Tomcat directory
sudo ln -sf $TOMCAT_DIR/${TOMCAT_VERSION} $LATEST_DIR

# Set appropriate permissions
sudo chown -R tomcat:tomcat $TOMCAT_DIR
sudo chmod -R 750 $TOMCAT_DIR

# Set execute permissions for startup and shutdown scripts
sudo chmod 750 $LATEST_DIR/bin/*.sh

# Create tomcat.service systemd file
cat <<EOL | sudo tee /etc/systemd/system/tomcat.service
[Unit]
Description=Tomcat 9 servlet container
After=network.target

[Service]
Type=forking
User=tomcat
Group=tomcat
Environment="JAVA_HOME=$JAVA_HOME"
Environment="JAVA_OPTS=-Djava.security.egd=file:///dev/urandom"
Environment="CATALINA_BASE=$LATEST_DIR"
Environment="CATALINA_HOME=$LATEST_DIR"
Environment="CATALINA_PID=$LATEST_DIR/temp/tomcat.pid"
Environment="CATALINA_OPTS=-Xms512M -Xmx1024M -server -XX:+UseParallelGC"
ExecStart=$LATEST_DIR/bin/startup.sh
ExecStop=$LATEST_DIR/bin/shutdown.sh

[Install]
WantedBy=multi-user.target
EOL

# Backup server.xml and web.xml
sudo cp $LATEST_DIR/conf/server.xml $LATEST_DIR/conf/server.xml.backup
sudo cp $LATEST_DIR/conf/web.xml $LATEST_DIR/conf/web.xml.backup

# Add SSL configuration in server.xml
sudo sed -i '/<Service name="Catalina">/a \
    <Connector port="8443" protocol="org.apache.coyote.http11.Http11AprProtocol"\
        scheme="https" secure="true" SSLEnabled="true" maxThreads="150">\
         <SSLHostConfig protocols="TLSv1.2,TLSv1.3">\
            <Certificate certificateKeyFile="conf/privkey.pem"\
                         certificateFile="conf/cert.pem"\
                         certificateChainFile="conf/chain.pem" />\
        </SSLHostConfig>\
    </Connector>' $LATEST_DIR/conf/server.xml

# Add security constraints in web.xml
sudo sed -i '/<\/web-app>/i \
    <security-constraint>\
        <web-resource-collection>\
            <web-resource-name>Entire Application</web-resource-name>\
            <url-pattern>/*</url-pattern>\
        </web-resource-collection>\
        <user-data-constraint>\
            <transport-guarantee>CONFIDENTIAL</transport-guarantee>\
        </user-data-constraint>\
    </security-constraint>' $LATEST_DIR/conf/web.xml


# Validate the existence of the setenv.sh file
    if [ ! -f "$SETENV_FILE" ]; then
        echo "setenv.sh file not found at $SETENV_FILE. Exiting."
        exit 1
    fi

    # Copy the setenv.sh file to the Tomcat bin directory
    DESTINATION_FILE="$LATEST_DIR/bin/setenv.sh"
    echo "Copying setenv.sh to $DESTINATION_FILE..."
    sudo cp "$SETENV_FILE" "$DESTINATION_FILE"

# Set appropriate permissions
sudo chown -R tomcat:tomcat $TOMCAT_DIR
sudo chmod -R 750 $TOMCAT_DIR

# Set execute permissions for startup and shutdown scripts
sudo chmod 750 $LATEST_DIR/bin/*.sh


echo "Setting ownership and permissions ."

# Reload systemd, start, and enable Tomcat service
sudo systemctl daemon-reload
sudo systemctl start tomcat
sudo systemctl enable tomcat

# Check Tomcat service status
sudo systemctl status tomcat

echo "Tomcat installation and configuration completed successfully."
}


#!/bin/bash

move_jars_to_tomcat_lib() {
    echo "move_jars_to_tomcat_libs start"
    # Get the directory of the current script
    local script_dir="$(dirname "$(readlink -f "$0")")"

    # Define the source directory for JAR files
    local jar_source_dir="${script_dir}/tomcat_jars"

    # Define the destination directory (Tomcat lib)
    local tomcat_lib_dir="$LATEST_DIR/lib"

    # Ensure the source directory exists
    if [ ! -d "$jar_source_dir" ]; then
        echo "Source directory $jar_source_dir does not exist. Exiting."
        exit 1
    fi

    # Ensure the destination directory exists
    if [ ! -d "$tomcat_lib_dir" ]; then
        echo "Tomcat lib directory $tomcat_lib_dir does not exist. Exiting."
        exit 1
    fi

    # Move all JAR files from source to destination
    echo "Moving JAR files from $jar_source_dir to $tomcat_lib_dir..."
    sudo cp "$jar_source_dir"/*.jar "$tomcat_lib_dir/"

    # Check if the move was successful
    if [ $? -eq 0 ]; then
        echo "JAR files successfully moved to $tomcat_lib_dir."
    else
        echo "Failed to move JAR files. Please check permissions and paths."
        exit 1
    fi

    # Set ownership and permissions for the lib directory
    echo "Setting ownership and permissions for $tomcat_lib_dir..."
    sudo chown -R tomcat:tomcat "$tomcat_lib_dir"
    sudo chmod -R 750 "$tomcat_lib_dir"

    echo "JAR file migration completed successfully."

}

 


 