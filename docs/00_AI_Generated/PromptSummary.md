# Disease Curves

André's project.



## Date: 2026-02-22

### LLM: Claude Code

**Prompt:**

> I want to develop disease curves in a model of sepsis. First, I would like to model vital parameters (temperature, weight loss and glucose) and see if I can see specific dynamics for the animals who have died vs the ones who've survived.
> 
> 
> 
> The goal here would be to develop a mathematical model to do this. I have these vital parameters but, I can also add pathogen levels (CFU's at different organs) and certain percentages of immune cells. So I could start with simpler models and then increase their complexity.
> 
> 
> 
> Then, to estimate the parameters values, I would like to input the model into a bayesian framework; this could also serve afterwards as a predictive model, ideally.
> 
> 
> 
> Requirements for the analysis:
> 
> - The preference will be to use R and .qmd notebooks. However, if this is not possible, please feel free to go ahead and use .ipynb and pymc.
> 
> - Use the file structure as is. Workflow is where you will store everything analysis-related. The only two folders that must exist is 99_scripts and 98_notebooks. 
> 
> - In the workflow, produce a .md file explaining the workflow. 
> 
> - Both in the data and workflow folders, the folder nomenclature will be in order. E.g. data from the first step will be saved in 01_<stepname>
> 
> - The data will be stored in excel files. If you think it is useful, create a script to transform everything into a master .csv or a SQL database.
> 
> - Do not change anything in the file called PromptSummary.md
> 
> - Finally, this will be for a GitHub repository. Therefore, also create a README.md at the major folder. In that file, add the date of origin, my name as Reviewer but, provide as Author: "Claude", and the model you've used.
>   
>   Have fun!
