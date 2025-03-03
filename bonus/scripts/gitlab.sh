#!/bin/bash

GITLAB_DOMAIN="gitlab.local"
GITLAB_PORT="8080"
GITLAB_URL="http://${GITLAB_DOMAIN}:8080"
GITLAB_API="${GITLAB_URL}/api/v4"

GITLAB_ROOT_USERNAME="root"
GITLAB_ROOT_PASSWORD=$(kubectl -n gitlab get secret gitlab-gitlab-initial-root-password -o jsonpath="{.data.password}" | base64 -d)

GITLAB_USER_EMAIL="lhutt@student.42mulhouse.fr"
GITLAB_USER_USERNAME="lhutt"
GITLAB_USER_NAME="lhutt"
GITLAB_USER_PASSWORD=$(openssl rand -base64 32)

PROJECT_IMPORT_URL="https://github.com/lucas-ht/lhutt-iot-app.git"

function dependencies() {
    info "Updating package list..."
    run sudo apt-get update || { error "APT update failed"; exit 1; }

    info "Installing dependencies..."
    run sudo apt-get install -y jq || { error "Failed to install dependencies"; exit 1; }
    success "Dependencies installed successfully.\n"
}

function generate_token() {
    [ $1 ] || { return 1; }
    local username=$2
    local password=$3

    info "Generating OAuth token for ${username}..."

    local tokens_response
    tokens_response=$(curl -fsSL -X POST    \
        --form "grant_type=password"        \
        --form "username=${username}"       \
        --form "password=${password}"       \
        "${GITLAB_URL}/oauth/token")

    if [ $? -ne 0 ]; then
        error "Failed to generate token"
        exit 1
    fi

    eval $1=$(echo ${tokens_response} | jq -r '.access_token')
    success "Token generated successfully.\n"
}

function create_user() {
    [ $1 ] || { return 1; }
    local token=$2
    local user_email=$3
    local user_username=$4
    local user_name=$5
    local user_password=$6

    info "Getting users..."
    local users_response
    users_response=$(curl -fsSL -X GET                \
        --header "Authorization: Bearer ${token}"   \
        "${GITLAB_API}/users?username=${user_username}")

    if [ $? -ne 0 ]; then
        error "Failed to get users"
        exit 1
    fi

    success "Users fetched successfully."

    local user_id=$(echo "${users_response}" | jq --arg username "${user_username}" '.[] | select(.username == $username) | .id')
    if [ -n "${user_id}" ]; then
        info "User '${user_username}' already exists, skipping creation..."

        eval $1=${user_id}
        success "User fetched successfully.\n"
        return 0
    fi

    info "Creating user ${user_username}..."

    local user_response
    user_response=$(curl -fsSL -X POST              \
        --header "Authorization: Bearer ${token}"   \
        --header "Content-Type: application/json"   \
        --data "{
            \"email\": \"${user_email}\",
            \"username\": \"${user_username}\",
            \"name\": \"${user_name}\",
            \"password\": \"${user_password}\",
            \"skip_confirmation\": true
        }"                                          \
        "${GITLAB_API}/users")

    if [ $? -ne 0 ]; then
        error "Failed to create user"
        exit 1
    fi

    eval $1=$(echo ${user_response} | jq -r '.id')
    success "User created successfully.\n"
}

function create_project() {
    [ $1 ] || { return 1; }
    local token=$2
    local project_name=$3
    local project_description=$4

    info "Getting projects..."
    local projects_response
    projects_response=$(curl -fsSL -X GET           \
        --header "Authorization: Bearer ${token}"   \
        "${GITLAB_API}/projects?owned=true")

    if [ $? -ne 0 ]; then
        error "Failed to get projects"
        exit 1
    fi

    local project_http_url=$(echo "${projects_response}" | jq --arg name "${project_name}" '.[] | select(.name == $name) | .http_url_to_repo')
    if [ -n "${project_http_url}" ]; then
        info "Project '${project_name}' already exists, skipping creation..."

        project_http_url="${project_http_url/http:\/\/${GITLAB_DOMAIN}/http:\/\/${GITLAB_DOMAIN}:${GITLAB_PORT}}"
        eval $1=${project_http_url}
        success "Project fetched successfully.\n"
        return 0
    fi

    info "Creating new project..."
    project_response=$(curl -fsSL -X POST                        \
        --header "Authorization: Bearer ${token}"  \
        --header "Content-Type: application/json"       \
        --data "{
            \"name\": \"${project_name}\",
            \"description\": \"${project_description}\",
            \"visibility\": \"public\"
        }"                                              \
        "${GITLAB_API}/projects")

    if [ $? -ne 0 ]; then
        error "Failed to create project"
        exit 1
    fi

    project_http_url=$(echo "${project_response}" | jq -r '.http_url_to_repo')
    project_http_url="${project_http_url/http:\/\/${GITLAB_DOMAIN}/http:\/\/${GITLAB_DOMAIN}:${GITLAB_PORT}}"
    eval $1=${project_http_url}
    success "Project created successfully.\n"
}

function import_project() {
    local user_username=$1
    local user_password=$2
    local import_url=$3
    local remote_url=$4

    local temp_dir=$(mktemp -d)

    info "Cloning project..."
    git clone "${import_url}" "${temp_dir}" || { error "Failed to clone project"; exit 1; }
    success "Project cloned successfully."

    info "Adding remote..."
    git -C "${temp_dir}" remote add gitlab "${remote_url}" || { error "Failed to add remote"; exit 1; }
    success "Remote added successfully."

    info "Setting up GitLab user..."
    git -C "${temp_dir}" config --local user.name "lhutt" || { error "Failed to set up GitLab user"; exit 1; }
    git -C "${temp_dir}" config --local user.email "lhutt@student.42mulhouse.fr" || { error "Failed to set up GitLab user"; exit 1; }
    success "GitLab user set up successfully."

    info "Configuring Git credentials..."
    git config --global credential.helper store
    printf "protocol=http\nhost=%s\nusername=%s\npassword=%s\n\n" "${GITLAB_DOMAIN}:${GITLAB_PORT}" "${user_username}" "${user_password}" | git credential approve
    success "Git credentials configured successfully."

    info "Pushing project..."
    git -C "${temp_dir}" push --set-upstream gitlab --all || { error "Failed to push project"; exit 1; }
    success "Project pushed successfully."
}

source ./format.sh --source-only

dependencies

generate_token gitlab_root_token "${GITLAB_ROOT_USERNAME}" "${GITLAB_ROOT_PASSWORD}"

create_user user_id "${gitlab_root_token}" "${GITLAB_USER_EMAIL}" "${GITLAB_USER_USERNAME}" "${GITLAB_USER_NAME}" "${GITLAB_USER_PASSWORD}"
important "Access GitLab with username '${BOLD}${GITLAB_USER_USERNAME}${NO_COLOR}${MAGENTA}' and password '${BOLD}${GITLAB_USER_PASSWORD}${NO_COLOR}${MAGENTA}'."

generate_token gitlab_user_token "${GITLAB_USER_USERNAME}" "${GITLAB_USER_PASSWORD}"

create_project project_http "${gitlab_user_token}" "lhutt-iot-app" "Inception of Things Application"
import_project "${GITLAB_USER_USERNAME}" "${GITLAB_USER_PASSWORD}" "${PROJECT_IMPORT_URL}" "${project_http}"
