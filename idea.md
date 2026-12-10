I want to create a Docker a e to serve as a Development environment. I want to start it as an image, open shell inside it and be able to start my coding agent which is Py and Herder.

Don't create the image itself (the Dockerfile). I want to create a detail specification for an LLM to create it. I want to explore the important definitions of the image. Which are - the base imege? How the packeckaes are installed? What particular packages to include and things like that.

Let's explore the following questions. First, what is the base image? I want to be able to use th s docker container to develop different apps, for example .NET applications or Node.js applications. Should the image start with some of the package managers or should it be adapted for the development runtntime?

The other question is what pacakge manager should it use. For emxamlpe, of course the default    package manager should be inslled with the distribution package manager. For emxample APT for Ubuntu etc. I know, for example, that there exists a Nix. Would it be better to use it in some way?

About sudo, I want the image to have a dedicated user that is not allowed to use sudo. For example, I don't want the agents to install or modify the image. But if the agent tries to use sudo, I want a prompt (in stdio) to appear that explains that this is a development image and the model should explain what it wants to modify, so I can add it to my Dockerfile eventually. Probably I will need two users: one for me if I want to use sudo, or maybe the sudo password. Or jsut leave the agent be able to use sudo? What is the best approcah?

About the packages, I would like to use this container as a development environment. I will use Herder to start the agent, but eventually I will need to review or edit files manually. I want, if possible, some mouse-friendly editor and other tools that would help me with the. to improve my development experience. I know about Ranger (or something) that allows exploration files. I also know about LazyGit, probably something like that, or it actually.

Please create the specification with included options for me to edit and remove eventually.