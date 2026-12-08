\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{Layout/main-layout}

\DeclareOption*{\PassOptionsToClass{\CurrentOption}{article}}
\ProcessOptions\relax
\LoadClass[10pt,a4paper]{article}

\RequirePackage[utf8]{inputenc}
\RequirePackage[T5]{fontenc}
\RequirePackage[vietnamese]{babel}
\RequirePackage{anyfontsize,amsmath,amssymb}

\RequirePackage{geometry,graphicx,indentfirst,setspace}
\RequirePackage{booktabs}
\RequirePackage[center]{caption}
\RequirePackage{titlesec,titletoc}

\RequirePackage{fancyhdr,hyperref}
\RequirePackage[numbers,square,sort]{natbib}

% Custom metadata commands
\newcommand{\@upperuniname}{Đại học Quốc gia Thành phố Hồ Chí Minh}
\newcommand{\@uniname}{Trường Đại học Bách Khoa}

\newcommand{\@deptname}{Khoa Khoa học và Kỹ thuật Máy tính}
\newcommand{\deptname}[1]{\renewcommand{\@deptname}{#1}}

\newcommand{\@coursename}{Hệ Cơ Sở Dữ Liệu}
\newcommand{\coursename}[1]{\renewcommand{\@coursename}{#1}}

\newcommand{\@reporttype}{Báo cáo Bài tập lớn số 2 -- Phần 1 \& 2 \& 3}
\newcommand{\reporttype}[1]{\renewcommand{\@reporttype}{#1}}

\newcommand{\@semesterinfo}{HK261 -- Lớp: TN01 (Thứ Sáu, tiết 2, Phòng: C6 - 508)}
\newcommand{\semesterinfo}[1]{\renewcommand{\@semesterinfo}{#1}}

\newcommand{\@groupinfo}{Nhóm: 2}
\newcommand{\groupinfo}[1]{\renewcommand{\@groupinfo}{#1}}

\renewcommand{\@title}{Tiêu đề báo cáo}

\newcommand{\@advisor}{Giảng viên hướng dẫn}
\newcommand{\advisor}[1]{\renewcommand{\@advisor}{#1}}

\newcommand{\@stuname}{Sinh viên thực hiện}
\newcommand{\stuname}[1]{\renewcommand{\@stuname}{#1}}

\newcommand{\@reportplace}{TP. Hồ Chí Minh}
\newcommand{\reportplace}[1]{\renewcommand{\@reportplace}{#1}}

\newcommand{\@reporttime}{Tháng 12/2026}
\newcommand{\reporttime}[1]{\renewcommand{\@reporttime}{#1}}

% Page geometry
\geometry{
    paper=a4paper,
    left=2.5cm,
    right=2.5cm,
    vmargin=2cm,
    includeheadfoot=true,
    headheight=38pt
}

\setstretch{1.25}
\raggedbottom
\renewcommand{\arraystretch}{1.2}

% Section & TOC depth
\setcounter{secnumdepth}{3}
\setcounter{tocdepth}{3}

% Counter numbering per section
\AtBeginDocument{\counterwithin{equation}{section}}
\AtBeginDocument{\counterwithin{table}{section}}
\AtBeginDocument{\counterwithin{figure}{section}}

% Vietnamese headings
\addto\captionsvietnamese{%
    \renewcommand{\contentsname}{MỤC LỤC}%
    \renewcommand{\figurename}{Hình}%
    \renewcommand{\tablename}{Bảng}%
    \renewcommand{\refname}{Tài liệu tham khảo}%
}

% Format top-level sections as "PHẦN X. <Title>" while keeping subsections 1.1, 1.2...
\titleformat{\section}
    {\normalfont\Large\bfseries}
    {PHẦN \thesection.}
    {0.5em}
    {}
\titlespacing*{\section}{0pt}{3.5ex plus 1ex minus .2ex}{2.3ex plus .2ex}

% Format \paragraph as a clean block heading (prevents listings/figure overlap)
\titleformat{\paragraph}[hang]
    {\normalfont\normalsize\bfseries}
    {}
    {0pt}
    {}
\titlespacing*{\paragraph}{0pt}{1.6ex plus 0.4ex minus .2ex}{0.5ex}

% Match "PHẦN X." formatting in Table of Contents
\titlecontents{section}
    [0em]
    {\addvspace{6pt}\bfseries}
    {PHẦN \thecontentslabel.\hspace{0.5em}}
    {}
    {\titlerule*[0.75pc]{.}\contentspage}

% Unnumbered sub-subsection helper (for Câu truy vấn 1..5, a./b./c., A./B./C.)
\newcommand{\reportitem}[1]{%
    \par\vspace{1.2ex}%
    \phantomsection%
    \subsubsection*{#1}%
    \addcontentsline{toc}{subsubsection}{#1}%
}

% Unnumbered major section helper (for BẢNG KÊ NHIỆM VỤ, ĐÁNH GIÁ, PHỤ LỤC)
\newcommand{\unnumberedpart}[1]{%
    \clearpage%
    \phantomsection%
    \section*{#1}%
    \addcontentsline{toc}{section}{#1}%
}

\hypersetup{
    colorlinks=true,
    linkcolor=black,
    citecolor=red,
    urlcolor=blue,
    unicode=true
}

\renewcommand{\headrulewidth}{0.3pt}
\renewcommand{\footrulewidth}{0pt}

\pagestyle{fancy}
\fancyhf{}

\if@twoside
    \fancyhead[EL]{
        \bfseries\small
        \begin{tabular}{rl}
            \begin{picture}(25pt,15pt)
                \put(0,-8pt){\includegraphics[width=20pt]{Graphics/hcmut.png}}
            \end{picture}
            \begin{tabular}{l}
                \ttfamily\@uniname  \\
                \ttfamily\@deptname \\
            \end{tabular}
        \end{tabular}
    }
    \fancyhead[OR]{
        \bfseries\small
        \begin{tabular}{rl}
            \begin{tabular}{r}
                \ttfamily\@uniname  \\
                \ttfamily\@deptname \\
            \end{tabular}
            \begin{picture}(25pt,15pt)
                \put(0,-8pt){\includegraphics[width=20pt]{Graphics/hcmut.png}}
            \end{picture}
        \end{tabular}
    }
\else
    \fancyhead[R]{
        \bfseries\small
        \begin{tabular}{rl}
            \begin{tabular}{r}
                \ttfamily\@uniname  \\
                \ttfamily\@deptname \\
            \end{tabular}
            \begin{picture}(25pt,15pt)
                \put(0,-8pt){\includegraphics[width=20pt]{Graphics/hcmut.png}}
            \end{picture}
        \end{tabular}
    }
\fi

\fancyfoot[C]{\thepage}

% Cover page matching Requirement.pdf Page 1 + HCMUT report format
\newcommand{\coverpage}{
    \pagestyle{empty}

    \vspace*{-2.5\baselineskip}
    \begin{center}
        \bfseries
        \MakeUppercase{\@upperuniname}

        \MakeUppercase{\@uniname}

        \MakeUppercase{\@deptname}
        \vfill
        \includegraphics[scale=0.38]{Graphics/hcmut.png}
        \vfill
        \begin{tabular}{c}
            \large\MakeUppercase{\@reporttype} \\
            \large MÔN \MakeUppercase{\@coursename} \\[4pt]
            \midrule \\[2pt]
            \normalsize\normalfont\@semesterinfo \\
            \normalsize\bfseries\@groupinfo \\[8pt]
            \LARGE\bfseries\parbox[c]{\dimexpr\linewidth-2\tabcolsep\relax}{\centering Chủ đề: \@title} \\[8pt]
            \bottomrule
        \end{tabular}
        \vfill
        \mdseries
        \begin{tabular}{rll}
            \textbf{Giảng viên hướng dẫn:} \@advisor \\[6pt]
            \textbf{Danh sách thành viên:} \@stuname \\
        \end{tabular}
        \vfill
        \bfseries\MakeUppercase{\@reportplace, \@reporttime}
        \mdseries
    \end{center}

    \cleardoublepage
    \pagestyle{fancy}
}
