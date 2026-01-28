import os, httpclient, json, strutils, strformat, times

const
  GITHUB_API = "https://api.github.com/users/"
  UPDATE_INTERVAL = 300  # 5 minutes in seconds

type
  GitHubUser = object
    login: string
    name: string
    public_repos: int
    followers: int
    following: int
    created_at: string
    html_url: string

  GitHubRepo = object
    name: string
    description: string
    stargazers_count: int
    forks_count: int
    language: string
    updated_at: string

proc clearScreen() =
  ## Clear terminal screen
  when defined(windows):
    discard execShellCmd("cls")
  else:
    discard execShellCmd("clear")

proc getGitHubUser(username: string): GitHubUser =
  ## Fetch GitHub user information
  let client = newHttpClient()
  client.headers = newHttpHeaders({
    "User-Agent": "Nim-GitHub-Stats",
    "Accept": "application/vnd.github.v3+json"
  })
  
  try:
    let response = client.get(GITHUB_API & username)
    if response.code == Http200:
      let data = parseJson(response.body)
      return GitHubUser(
        login: data["login"].getStr(),
        name: data["name"].getStr(),
        public_repos: data["public_repos"].getInt(),
        followers: data["followers"].getInt(),
        following: data["following"].getInt(),
        created_at: data["created_at"].getStr(),
        html_url: data["html_url"].getStr()
      )
  except:
    echo "Error fetching data: ", getCurrentExceptionMsg()

proc getGitHubRepos(username: string): seq[GitHubRepo] =
  ## Fetch user's repositories
  let client = newHttpClient()
  client.headers = newHttpHeaders({
    "User-Agent": "Nim-GitHub-Stats",
    "Accept": "application/vnd.github.v3+json"
  })
  
  try:
    let response = client.get(GITHUB_API & username & "/repos?sort=updated&per_page=5")
    if response.code == Http200:
      let data = parseJson(response.body)
      for repo in data.items:
        result.add(GitHubRepo(
          name: repo["name"].getStr(),
          description: repo["description"].getStr("No description"),
          stargazers_count: repo["stargazers_count"].getInt(),
          forks_count: repo["forks_count"].getInt(),
          language: repo["language"].getStr("Not specified"),
          updated_at: repo["updated_at"].getStr()
        ))
  except:
    echo "Error fetching repos: ", getCurrentExceptionMsg()

proc displayStats(user: GitHubUser, repos: seq[GitHubRepo]) =
  ## Display formatted statistics
  clearScreen()
  
  let currentTime = now().format("yyyy-MM-dd HH:mm:ss")
  
  echo """
╔════════════════════════════════════════════════════════╗
║                  GitHub Live Stats                     ║
╠════════════════════════════════════════════════════════╣
"""
  
  echo fmt"║ User: {user.name} (@{user.login})"
  echo "║ Profile: " & user.html_url
  echo fmt"║ Repositories: {user.public_repos:<5} Followers: {user.followers:<5} Following: {user.following:<5}"
  echo "╠════════════════════════════════════════════════════════╣"
  echo "║                    Recent Repositories                 ║"
  echo "╠════════════════════════════════════════════════════════╣"
  
  for i, repo in repos:
    let updated = parse(repo.updated_at, "yyyy-MM-dd'T'HH:mm:ss'Z'").format("MMM dd")
    echo fmt"║ {i+1}. {repo.name:<25} {repo.language:<15}"
    echo fmt"║    STARS: {repo.stargazers_count:<5} 🍴 {repo.forks_count:<5} DATE: {updated}"
    
    if repo.description.len > 0:
      let desc = if repo.description.len > 45: repo.description[0..44] & "..." else: repo.description
      echo "║    " & desc
    
    echo "║"
  
  echo "╠════════════════════════════════════════════════════════╣"
  echo fmt"║ Last updated: {currentTime:<40} ║"
  echo "╚════════════════════════════════════════════════════════╝"

proc main() =
  let username = "Nightfall35"  # Change this
  
  while true:
    try:
      let user = getGitHubUser(username)
      let repos = getGitHubRepos(username)
      
      if user.login != "":
        displayStats(user, repos)
      else:
        echo "Could not fetch GitHub data"
      
      sleep(UPDATE_INTERVAL * 1000)  # Convert to milliseconds
      
    except:
      echo "Error: ", getCurrentExceptionMsg()
      sleep(60000)  # Wait 1 minute before retry on error

when isMainModule:
  main()