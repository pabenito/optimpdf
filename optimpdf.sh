#!/bin/sh 

usage(){
  command=$1
  printf "%s [OPTION] [INPUT]*\n\n" "$command"
  printf "[OPTION]:\n\t[-h]\tShow help.\n\t[-k]\tKeep original PDFs.\n\t[-r]\tSearch recursively for PDFs/\n"
  printf "[INPUT]: There are some posible inputs\n\t[PDF]\tA single PDF.\n\t[Pattern]\tA pattern matching some PDFs, i.e. team*\n\t[Directory]\tA directory. If not specified the directory is the working directory.\n"
}

optimize_pdf(){
  local path=$1
  local keep_original=$2
  
  local ext="${path##*.}"
  local path_without_ext=${path%.*}
  local path_original="${path_without_ext}_original.pdf"

  cp "$path" "$path_original" || return 1
  gs -q -dNOPAUSE -dBATCH -dSAFER -sDEVICE=pdfwrite -dCompatibilityLevel=1.4 -dPDFSETTINGS=/default -dEmbedAllFonts=true -dSubsetFonts=true -dColorpdfDownsampleType=/Bicubic -dColorpdfResolution=144 -dGraypdfDownsampleType=/Bicubic -dGraypdfResolution=144 -dMonopdfDownsampleType=/Bicubic -dMonopdfResolution=144 -dAutoRotatePages=/None "-sOutputFile=$path" "$path_original" || return 1

  if [ $keep_original = "false" ]
  then 
    rm "$path_original"
  fi
}

is_pdf(){
  [ -f "$1" ] && [ "${1##*.}" = "pdf" ]
}

check_dir_exists(){
  if [ ! -d "$1" ]
  then
    printf "Error: The specified directory '%s' does not exist\n" "$1" >&2
    exit 1
  fi
}

optimize_pdfs(){
  local input element i
  local expand_dirs=true
  local first_input=$1

  # Keep each path in its own argument. Each pass expands one directory
  # level, before any backups are created.
  while [ "$expand_dirs" = "true" ]
  do
    expand_dirs=false
    for input in "$@"
    do
      shift
      if is_pdf "$input"
      then
        set -- "$@" "$input"
        continue
      fi

      check_dir_exists "$input"
      if [ "$recursively" = "true" ]
      then
        for element in "$input"/* "$input"/.[!.]* "$input"/..?*
        do
          if [ -d "$element" ] && [ ! -L "$element" ]
          then
            set -- "$@" "$element"
            expand_dirs=true
          elif is_pdf "$element"
          then
            set -- "$@" "$element"
          fi
        done
      else
        for element in "$input"/*.pdf
        do
          if is_pdf "$element"
          then
            set -- "$@" "$element"
          fi
        done
      fi
    done
  done

  if [ "$#" -eq 0 ]
  then
    printf "There are no pdfs in the specified directory '%s'\n" "$first_input"
    return 0
  fi

  i=1
  for input in "$@"
  do
    printf "[%s/%s] %s\n" "$i" "$#" "$input"
    optimize_pdf "$input" "$keep_original" || return 1
    i=$((i+1))
  done
}

# Body

selffile=${0##*/}
selfname=${selffile%.*}

recursively="false"
keep_original="false"

while getopts "hrk" arg; do
  case $arg in
    h) # Display help.
      usage "$selfname"
      exit 0
      ;;
    r) # Keep original pdf 
      recursively="true"
      ;;
    k) # Keep original pdf 
      keep_original="true"
      ;;
  esac
done

shift "$((OPTIND - 1))"
printf "Searching PDFs...\n"

if [ "$#" -eq 0 ]
then
  set -- .
fi
optimize_pdfs "$@"
