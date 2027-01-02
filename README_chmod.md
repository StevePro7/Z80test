01-Jan-2027
Generic command to set chmod +x to all build.sh

cd ~/GitHub/StevePro7/Z80test

# Set
find . -type f -name 'build.sh' -exec chmod a+x {} +

# Check
find . -type f -name 'build.sh' ! -perm -111 -print