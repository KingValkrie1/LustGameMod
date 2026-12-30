"use client";
import { useState,useTransition } from "react";
import { createCommentAction } from "@/features/comments/actions";
export function CommentForm({videoId}:{videoId:string}){const [body,setBody]=useState(""),[message,setMessage]=useState(""),[busy,start]=useTransition();return <form className="comment-form" onSubmit={e=>{e.preventDefault();start(async()=>{const result=await createCommentAction({videoId,body});if(result?.error)setMessage(result.error);else{setBody("");setMessage("Comment posted.")}})}}><label htmlFor="comment-body">Add a comment</label><textarea id="comment-body" maxLength={10000} value={body} onChange={e=>setBody(e.target.value)} required/><button disabled={busy||!body.trim()}>{busy?"Posting…":"Comment"}</button>{message&&<p role="status">{message}</p>}</form>}
