#!/bin/bash

#######################################################################
# AWS Login Demo Script
# Based on: "Simplified developer access to AWS with 'aws login'"
# AWS Security Blog - November 19, 2025
#
# Requirements: AWS CLI v2.32.0 or later
#######################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_header() {
    echo -e "\n${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}\n"
}

print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

#######################################################################
# 1. Check AWS CLI Version
#######################################################################
check_cli_version() {
    print_header "Step 1: Checking AWS CLI Version"
    
    if ! command -v aws &> /dev/null; then
        print_error "AWS CLI is not installed!"
        echo "Install it from: https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html"
        exit 1
    fi
    
    CLI_VERSION=$(aws --version 2>&1 | cut -d'/' -f2 | cut -d' ' -f1)
    REQUIRED_VERSION="2.32.0"
    
    print_info "Current AWS CLI version: $CLI_VERSION"
    print_info "Required version: $REQUIRED_VERSION or later"
    
    # Simple version comparison
    if [[ "$(printf '%s\n' "$REQUIRED_VERSION" "$CLI_VERSION" | sort -V | head -n1)" != "$REQUIRED_VERSION" ]]; then
        print_error "AWS CLI version is too old. Please upgrade to v2.32.0 or later."
        echo "Run: curl 'https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip' -o 'awscliv2.zip'"
        exit 1
    fi
    
    print_info "✓ AWS CLI version is compatible!"
}

#######################################################################
# 2. Basic AWS Login (Default Profile)
#######################################################################
demo_basic_login() {
    print_header "Step 2: Basic AWS Login"
    
    echo "This will open your default browser for authentication."
    echo "You can sign in with:"
    echo "  - Root user credentials"
    echo "  - IAM user credentials"
    echo "  - Federated identity (SSO)"
    echo ""
    
    read -p "Press Enter to run 'aws login' or Ctrl+C to skip..."
    
    aws login
    
    print_info "Verifying identity..."
    aws sts get-caller-identity
}

#######################################################################
# 3. AWS Login with Named Profile
#######################################################################
demo_profile_login() {
    print_header "Step 3: AWS Login with Named Profile"
    
    local PROFILE_NAME="${1:-dev}"
    
    echo "Creating/updating profile: $PROFILE_NAME"
    echo ""
    
    read -p "Press Enter to run 'aws login --profile $PROFILE_NAME' or Ctrl+C to skip..."
    
    aws login --profile "$PROFILE_NAME"
    
    print_info "Verifying identity for profile '$PROFILE_NAME'..."
    aws sts get-caller-identity --profile "$PROFILE_NAME"
}

#######################################################################
# 4. Remote Server Login (No Browser Access)
#######################################################################
demo_remote_login() {
    print_header "Step 4: Remote Server Login (--remote flag)"
    
    echo "Use this when working on a remote server without browser access."
    echo "The CLI will display a URL and code to enter on a device with browser access."
    echo ""
    echo "Command: aws login --remote"
    echo ""
    
    read -p "Press Enter to run 'aws login --remote' or Ctrl+C to skip..."
    
    aws login --remote
}

#######################################################################
# 5. List Available Sessions
#######################################################################
demo_list_sessions() {
    print_header "Step 5: Check Current Session"
    
    print_info "Current caller identity:"
    aws sts get-caller-identity 2>/dev/null || print_warn "No active session found"
    
    echo ""
    print_info "Configured profiles in ~/.aws/config:"
    grep '^\[profile' ~/.aws/config 2>/dev/null | sed 's/\[profile /  - /g' | sed 's/\]//g' || echo "  No profiles found"
    
    echo ""
    print_info "Default profile:"
    grep '^\[default' ~/.aws/config 2>/dev/null && echo "  Found" || echo "  Not configured"
}

#######################################################################
# 6. SSL Certificate Fix (Common Issue)
#######################################################################
show_ssl_fix() {
    print_header "Troubleshooting: SSL Certificate Issues"
    
    echo "If you encounter SSL certificate errors like:"
    echo "  'SSL validation failed... certificate verify failed'"
    echo ""
    echo "Try setting the AWS_CA_BUNDLE environment variable:"
    echo ""
    echo "# macOS (check these locations):"
    echo "export AWS_CA_BUNDLE=/etc/ssl/cert.pem"
    echo "export AWS_CA_BUNDLE=/usr/local/etc/openssl/cert.pem"
    echo "export AWS_CA_BUNDLE=/opt/homebrew/etc/ca-certificates/cert.pem"
    echo ""
    echo "# Linux (check these locations):"
    echo "export AWS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt"
    echo "export AWS_CA_BUNDLE=/etc/pki/tls/certs/ca-bundle.crt"
}

#######################################################################
# 7. IAM Policy for aws login
#######################################################################
show_iam_policy() {
    print_header "IAM Policy Required for aws login"
    
    echo "To allow users to use 'aws login', add these IAM actions:"
    echo ""
    cat << 'EOF'
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "signin:AuthorizeOAuth2Access",
                "signin:CreateOAuth2Token"
            ],
            "Resource": "*"
        }
    ]
}
EOF
    echo ""
    echo "Or use the managed policy: SignInLocalDevelopmentAccess"
    echo ""
    echo "To DENY access via SCP (for Organizations):"
    cat << 'EOF'
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Deny",
            "Action": [
                "signin:AuthorizeOAuth2Access",
                "signin:CreateOAuth2Token"
            ],
            "Resource": "*"
        }
    ]
}
EOF
}

#######################################################################
# Main Menu
#######################################################################
show_menu() {
    print_header "AWS Login Demo - Main Menu"
    
    echo "1) Check AWS CLI version"
    echo "2) Basic aws login (default profile)"
    echo "3) Login with named profile"
    echo "4) Remote server login (--remote)"
    echo "5) List current sessions/profiles"
    echo "6) Show SSL certificate fix"
    echo "7) Show required IAM policy"
    echo "8) Run all checks (no login)"
    echo "q) Quit"
    echo ""
}

main() {
    while true; do
        show_menu
        read -p "Select option: " choice
        
        case $choice in
            1) check_cli_version ;;
            2) demo_basic_login ;;
            3) 
                read -p "Enter profile name (default: dev): " profile
                demo_profile_login "${profile:-dev}"
                ;;
            4) demo_remote_login ;;
            5) demo_list_sessions ;;
            6) show_ssl_fix ;;
            7) show_iam_policy ;;
            8)
                check_cli_version
                demo_list_sessions
                show_ssl_fix
                show_iam_policy
                ;;
            q|Q) 
                print_info "Goodbye!"
                exit 0
                ;;
            *)
                print_warn "Invalid option. Please try again."
                ;;
        esac
        
        echo ""
        read -p "Press Enter to continue..."
    done
}

# Run if not sourced
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi